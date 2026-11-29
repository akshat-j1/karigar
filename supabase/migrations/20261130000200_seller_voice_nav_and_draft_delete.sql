alter table public.pending_actions drop constraint pending_actions_intent_check;
alter table public.pending_actions add constraint pending_actions_intent_check
  check (intent in ('createShop', 'createProduct', 'updateStock',
    'recordReceivable', 'recordPayment', 'updateProductPrice', 'editShopName',
    'transitionOrder'));

create or replace function public.execute_voice_action(p_id uuid, p_decision boolean, p_hmac text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  pending public.pending_actions;
  shop uuid;
  created uuid;
  price bigint;
  quantity bigint;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select * into pending from public.pending_actions
  where id = p_id and user_id = caller and hmac = p_hmac and p_decision is not null
    and used_at is null and superseded_at is null and expires_at > now()
  for update;
  if not found then raise exception 'Action unavailable'; end if;
  if p_decision then
    if pending.intent = 'createShop' then
      insert into public.seller_profiles(owner_user_id, shop_name, artisan_name)
      values (caller, pending.payload->>'name', pending.payload->>'artisan') returning id into created;
    elsif pending.intent = 'editShopName' then
      update public.seller_profiles
      set shop_name = btrim(pending.payload->>'name')
      where owner_user_id = caller
      returning id into created;
      if not found then raise exception 'Shop unavailable' using errcode = '42501'; end if;
    elsif pending.intent = 'createProduct' then
      select id into strict shop from public.seller_profiles where owner_user_id = caller;
      price := (pending.payload->>'price')::bigint;
      quantity := (pending.payload->>'quantity')::bigint;
      if price is null or not (price between 1 and 10000000)
        or quantity is null or not (quantity between 0 and 100000) then
        raise exception 'Invalid price or quantity' using errcode = '22023';
      end if;
      insert into public.products(shop_id, title_en, title_hi, description_en, description_hi, category, price_inr, stock_count)
      values (shop, pending.payload->>'name', pending.payload->>'name',
        pending.payload->>'description', pending.payload->>'description',
        pending.payload->>'category', price, quantity) returning id into created;
    elsif pending.intent = 'updateProductPrice' then
      price := (pending.payload->>'price')::bigint;
      if price is null or price not between 1 and 10000000 then
        raise exception 'Invalid price' using errcode = '22023';
      end if;
      update public.products p set price_inr = price
      from public.seller_profiles s
      where p.id = (pending.payload->>'productId')::uuid
        and p.shop_id = s.id and s.owner_user_id = caller
      returning p.id into created;
      if not found then
        raise exception 'Product unavailable' using errcode = '42501';
      end if;
    elsif pending.intent = 'updateStock' then
      created := (pending.payload->>'productId')::uuid;
      perform public.seller_set_stock(created, (pending.payload->>'quantity')::integer);
    elsif pending.intent = 'transitionOrder' then
      created := (pending.payload->>'orderId')::uuid;
      perform public.seller_transition_order(created, pending.payload->>'nextStatus');
    elsif pending.intent in ('recordReceivable','recordPayment') then
      select id into strict shop from public.seller_profiles where owner_user_id = caller;
      price := (pending.payload->>'amount')::bigint;
      if price is null or not (price between 1 and 10000000) then
        raise exception 'Invalid amount' using errcode = '22023';
      end if;
      if pending.intent = 'recordPayment' then
        select id into strict created from public.khata_entries
        where id = (pending.payload->>'khataId')::uuid
          and shop_id = shop and direction = 'they_owe' and amount_inr = price
          and lower(btrim(customer_name)) = lower(btrim(pending.payload->>'customer'));
        perform public.seller_mark_khata_paid(created, shop);
      else
        insert into public.khata_entries(shop_id, customer_name, amount_inr, direction)
        values (shop, btrim(pending.payload->>'customer'), price, 'they_owe')
        returning id into created;
      end if;
    end if;
  end if;
  update public.pending_actions set used_at = now() where id = pending.id;
  insert into public.saathi_audit_log (user_id, task_id, tool, payload_hash, outcome)
  values (caller, pending.id, pending.intent,
    encode(sha256(convert_to(pending.payload::text, 'UTF8')), 'hex'),
    case when p_decision then 'success' else 'cancelled' end);
  return jsonb_build_object('kind', case when p_decision then 'confirmationReply' else 'cancelled' end,
    'intent', pending.intent, 'entityId', created);
end;
$$;

create or replace function public.seller_delete_draft_product(p_product_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  target_status text;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select p.moderation_status into target_status
  from public.products p
  join public.seller_profiles s on s.id = p.shop_id
  where p.id = p_product_id and s.owner_user_id = caller
  for update of p;
  if not found then raise exception 'Product not found' using errcode = '42501'; end if;
  if target_status not in ('draft', 'pending_review', 'rejected') then
    raise exception 'Only unpublished listings can be deleted' using errcode = '22023';
  end if;
  if exists (select 1 from public.order_items where product_id = p_product_id) then
    raise exception 'Ordered listing cannot be deleted' using errcode = '22023';
  end if;
  delete from public.cart_items where product_id = p_product_id;
  delete from public.saved_items where product_id = p_product_id;
  delete from public.product_media where product_id = p_product_id;
  delete from public.products where id = p_product_id;
end;
$$;
revoke all on function public.seller_delete_draft_product(uuid) from public, anon, authenticated;
grant execute on function public.seller_delete_draft_product(uuid) to authenticated;
