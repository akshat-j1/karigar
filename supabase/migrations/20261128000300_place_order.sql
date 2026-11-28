create function public.place_order(p_idempotency_key uuid, p_items jsonb)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  buyer_id uuid := auth.uid();
  order_row public.orders;
  shop_row public.seller_profiles;
  product_row public.products;
  ordered_shop_id uuid;
  item record;
  normalized jsonb;
begin
  if buyer_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if p_idempotency_key is null or jsonb_typeof(p_items) is distinct from 'array' then
    raise exception 'Order key and items required' using errcode = '22023';
  end if;
  if jsonb_array_length(p_items) not between 1 and 100 then
    raise exception 'Order must contain 1 to 100 items' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_to_recordset(p_items) as x(product_id uuid, quantity integer)
    where x.product_id is null or x.quantity is null or x.quantity not between 1 and 10000
  ) then
    raise exception 'Invalid order item' using errcode = '22023';
  end if;
  select jsonb_agg(jsonb_build_object('product_id', product_id, 'quantity', quantity)
    order by product_id) into normalized
  from (
    select product_id, sum(quantity) as quantity
    from jsonb_to_recordset(p_items) as x(product_id uuid, quantity integer)
    group by product_id
  ) as lines;
  if exists (select 1 from jsonb_to_recordset(normalized) as x(quantity bigint)
    where x.quantity > 10000) then
    raise exception 'Invalid combined quantity' using errcode = '22023';
  end if;

  -- Serialize retries for this buyer/key before reading or modifying stock.
  perform pg_advisory_xact_lock(hashtextextended(buyer_id::text || ':' || p_idempotency_key::text, 0));
  select * into order_row from public.orders
  where buyer_user_id = buyer_id and idempotency_key = p_idempotency_key;
  if found then
    if order_row.request_items <> normalized then
      raise exception 'Order key already used with different items' using errcode = '22023';
    end if;
    return order_row;
  end if;

  select p.shop_id into ordered_shop_id from public.products p
  where p.id = (normalized->0->>'product_id')::uuid;
  select * into shop_row from public.seller_profiles
  where id = ordered_shop_id for share;
  if not found or shop_row.approval_status <> 'approved' then
    raise exception 'Product unavailable' using errcode = 'P0001';
  end if;
  insert into public.orders (
    buyer_user_id, shop_id, seller_user_id, shop_name, idempotency_key, request_items
  ) values (
    buyer_id, shop_row.id, shop_row.owner_user_id, shop_row.shop_name, p_idempotency_key, normalized
  ) returning * into order_row;

  for item in select * from jsonb_to_recordset(normalized) as x(product_id uuid, quantity integer)
    order by product_id
  loop
    select * into product_row from public.products
    where id = item.product_id and shop_id = shop_row.id for update;
    if not found or product_row.moderation_status <> 'approved'
      or product_row.stock_count < item.quantity then
      raise exception 'Product unavailable' using errcode = 'P0001';
    end if;
    update public.products set stock_count = stock_count - item.quantity
    where id = product_row.id;
    insert into public.order_items (
      order_id, product_id, shop_id, seller_user_id, shop_name,
      product_title_en, product_title_hi, unit_price_inr, quantity
    ) values (
      order_row.id, product_row.id, shop_row.id, shop_row.owner_user_id, shop_row.shop_name,
      product_row.title_en, product_row.title_hi, product_row.price_inr, item.quantity
    );
  end loop;
  return order_row;
end;
$$;
revoke all on function public.place_order(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.place_order(uuid, jsonb) to authenticated;
