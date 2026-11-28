create function public.seller_set_stock(p_product_id uuid, p_stock integer) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_stock is null or not (p_stock between 0 and 100000) then
    raise exception 'Invalid stock' using errcode = '22023';
  end if;
  update public.products p set stock_count = p_stock
  from public.seller_profiles s
  where p.id = p_product_id and s.id = p.shop_id and s.owner_user_id = auth.uid();
  if not found then raise exception 'Product not found' using errcode = '42501'; end if;
end;
$$;
revoke all on function public.seller_set_stock(uuid,integer) from public, anon, authenticated;
grant execute on function public.seller_set_stock(uuid,integer) to authenticated;
