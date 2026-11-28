alter table public.orders drop constraint orders_status_check;
alter table public.orders add constraint orders_status_check
check (status in ('demo_placed','pending','confirmed','packed','shipped','delivered','cancelled'));

create function public.seller_transition_order(p_order_id uuid, p_status text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  current_order public.orders;
  line record;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select o.* into current_order from public.orders o
  join public.seller_profiles s on s.id = o.shop_id and s.owner_user_id = caller
  where o.id = p_order_id and o.seller_user_id = caller for update of o;
  if not found then raise exception 'Order not found' using errcode = '42501'; end if;
  if p_status is null or not (case current_order.status
    when 'demo_placed' then p_status in ('confirmed','cancelled')
    when 'pending' then p_status in ('confirmed','cancelled')
    when 'confirmed' then p_status in ('packed','cancelled')
    when 'packed' then p_status in ('shipped','cancelled')
    when 'shipped' then p_status in ('delivered','cancelled')
    else false end)
  then raise exception 'Invalid status transition' using errcode = '22023'; end if;
  if p_status = 'cancelled' then
    for line in select product_id, sum(quantity) as quantity from public.order_items
      where order_id = current_order.id and shop_id = current_order.shop_id
      group by product_id order by product_id
    loop
      update public.products set stock_count = stock_count + line.quantity
      where id = line.product_id and shop_id = current_order.shop_id;
    end loop;
  end if;
  update public.orders set status = p_status where id = p_order_id;
end;
$$;
revoke all on function public.seller_transition_order(uuid,text) from public, anon, authenticated;
grant execute on function public.seller_transition_order(uuid,text) to authenticated;
