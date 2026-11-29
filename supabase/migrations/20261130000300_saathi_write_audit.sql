grant insert on public.saathi_audit_log to service_role;
grant insert on public.ai_usage_events to service_role;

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
  insert into public.saathi_audit_log (user_id, tool, payload_hash, outcome)
  values (caller, 'deleteDraftProduct',
    encode(sha256(convert_to(p_product_id::text, 'UTF8')), 'hex'), 'success');
end;
$$;

create function public.seller_voice_order_reference(p_reference text)
returns table (id uuid, status text)
language plpgsql stable security invoker set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  reference text := lower(btrim(p_reference));
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  return query
    select o.id, o.status
    from public.orders o
    join public.seller_profiles s on s.id = o.shop_id
    where s.owner_user_id = caller
      and (o.id::text = reference or
        (reference ~ '^[0-9a-f]{8}$' and right(o.id::text, 8) = reference))
    limit 2;
end;
$$;
revoke all on function public.seller_voice_order_reference(text) from public, anon, authenticated;
grant execute on function public.seller_voice_order_reference(text) to authenticated;
