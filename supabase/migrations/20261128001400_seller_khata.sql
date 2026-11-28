create table public.khata_entries (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.seller_profiles(id),
  customer_name text not null check (length(btrim(customer_name)) between 1 and 120),
  amount_inr integer not null check (amount_inr between 1 and 10000000),
  direction text not null check (direction in ('they_owe','paid')),
  note text check (length(note) <= 300),
  created_at timestamptz not null default now()
);
alter table public.khata_entries enable row level security;
create index khata_entries_by_shop on public.khata_entries(shop_id, created_at desc);
revoke all on public.khata_entries from public, anon, authenticated;
grant select, insert (shop_id, customer_name, amount_inr, direction, note) on public.khata_entries to authenticated;
create policy khata_owner_read on public.khata_entries for select to authenticated using (exists (
  select 1 from public.seller_profiles s where s.id = shop_id and s.owner_user_id = (select auth.uid())
));
create policy khata_owner_add on public.khata_entries for insert to authenticated with check (exists (
  select 1 from public.seller_profiles s where s.id = shop_id and s.owner_user_id = (select auth.uid())
));

create function public.seller_mark_khata_paid(p_id uuid, p_shop_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  update public.khata_entries e set direction = 'paid' from public.seller_profiles s
  where e.id = p_id and e.shop_id = p_shop_id and e.direction = 'they_owe'
    and s.id = e.shop_id and s.owner_user_id = auth.uid();
  if not found then raise exception 'Entry is not outstanding'; end if;
end;
$$;
revoke all on function public.seller_mark_khata_paid(uuid,uuid) from public, anon, authenticated;
grant execute on function public.seller_mark_khata_paid(uuid,uuid) to authenticated;
