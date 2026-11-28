alter table public.seller_profiles add column verification_submitted_at timestamptz;

create function public.submit_seller_verification(p_shop_id uuid)
returns public.seller_profiles
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  shop public.seller_profiles;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  update public.seller_profiles set approval_status = 'pending', review_outcome_reason = null,
    verification_submitted_at = now()
  where id = p_shop_id and owner_user_id = caller and approval_status in ('pending', 'rejected')
    and nullif(btrim(city), '') is not null and cardinality(categories) > 0
  returning * into shop;
  if not found then raise exception 'Shop cannot be submitted'; end if;
  return shop;
end;
$$;
revoke all on function public.submit_seller_verification(uuid) from public, anon, authenticated;
grant execute on function public.submit_seller_verification(uuid) to authenticated;
