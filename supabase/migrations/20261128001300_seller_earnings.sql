create function public.seller_earnings(p_shop_id uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  day_start timestamptz := date_trunc('day', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata';
  totals jsonb;
begin
  if caller is null or not exists (
    select 1 from public.seller_profiles where id = p_shop_id and owner_user_id = caller
  ) then raise exception 'Shop not found' using errcode = '42501'; end if;
  select jsonb_build_object(
    'today', coalesce(sum(i.unit_price_inr::bigint * i.quantity) filter (where o.placed_at >= day_start),0),
    'seven_days', coalesce(sum(i.unit_price_inr::bigint * i.quantity) filter (where o.placed_at >= day_start - interval '6 days'),0),
    'thirty_days', coalesce(sum(i.unit_price_inr::bigint * i.quantity),0))
  into totals
  from public.orders o join public.order_items i on i.order_id = o.id and i.shop_id = o.shop_id
  where o.shop_id = p_shop_id and o.seller_user_id = caller and o.status <> 'cancelled'
    and o.placed_at >= day_start - interval '29 days' and o.placed_at < day_start + interval '1 day';
  return totals;
end;
$$;
revoke all on function public.seller_earnings(uuid) from public, anon, authenticated;
grant execute on function public.seller_earnings(uuid) to authenticated;
