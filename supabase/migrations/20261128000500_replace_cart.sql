create function public.replace_cart(p_items jsonb) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  buyer_id uuid := auth.uid();
begin
  if buyer_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_items) is distinct from 'array' then
    raise exception 'Cart items required' using errcode = '22023';
  end if;
  if jsonb_array_length(p_items) > 100 then
    raise exception 'Cart supports at most 100 lines' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_to_recordset(p_items) as x(product_id uuid, quantity integer)
    left join public.public_catalog p on p.id = x.product_id
    where p.id is null or x.quantity is null or x.quantity not between 1 and 10000
  ) then
    raise exception 'Cart item unavailable or invalid' using errcode = '22023';
  end if;
  perform 1 from public.profiles where id = buyer_id for update;
  delete from public.cart_items where user_id = buyer_id;
  insert into public.cart_items (user_id, product_id, quantity)
  select buyer_id, product_id, quantity
  from jsonb_to_recordset(p_items) as x(product_id uuid, quantity integer);
end;
$$;
revoke all on function public.replace_cart(jsonb) from public, anon, authenticated;
grant execute on function public.replace_cart(jsonb) to authenticated;
