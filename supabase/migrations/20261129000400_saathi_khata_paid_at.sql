alter table public.khata_entries add column paid_at timestamptz;

-- Existing paid rows have no recorded settlement time.
update public.khata_entries set paid_at = created_at where direction = 'paid';

create function public.set_khata_paid_at() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.direction = 'paid' then
    new.paid_at := coalesce(new.paid_at, statement_timestamp());
  else
    new.paid_at := null;
  end if;
  return new;
end;
$$;
revoke all on function public.set_khata_paid_at() from public, anon, authenticated;

create trigger khata_paid_at before insert or update of direction on public.khata_entries
for each row execute function public.set_khata_paid_at();

create or replace function public.seller_money_summary(p_period text default 'today') returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare caller uuid := auth.uid(); shop uuid; start_at timestamptz;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select id into shop from public.seller_profiles where owner_user_id = caller limit 1;
  if shop is null then return jsonb_build_object('received',0,'outstanding',0,'period',p_period); end if;
  start_at := case p_period
    when 'month' then date_trunc('month', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
    when 'week' then now() - interval '7 days'
    else date_trunc('day', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
  end;
  return jsonb_build_object(
    'received', coalesce((select sum(amount_inr) from public.khata_entries
      where shop_id = shop and direction = 'paid' and paid_at >= start_at),0),
    'outstanding', coalesce((select sum(amount_inr) from public.khata_entries
      where shop_id = shop and direction = 'they_owe'),0),
    'period', p_period
  );
end;
$$;
