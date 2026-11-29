grant select, insert on public.ai_usage_events to service_role;

create table public.voice_daily_quota (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  usage_date date not null,
  hits integer not null check (hits between 1 and 120)
);
alter table public.voice_daily_quota enable row level security;
revoke all on public.voice_daily_quota from public, anon, authenticated;
grant select, insert, update on public.voice_daily_quota to service_role;

create function public.consume_voice_daily_quota(p_user uuid) returns boolean
language plpgsql security invoker set search_path = ''
as $$
declare
  today date := (statement_timestamp() at time zone 'Asia/Kolkata')::date;
  accepted integer;
begin
  insert into public.voice_daily_quota as quota (user_id, usage_date, hits)
  values (p_user, today, 1)
  on conflict (user_id) do update
  set usage_date = today, hits = case when quota.usage_date < today then 1 else quota.hits + 1 end
  where quota.usage_date < today or quota.hits < 120
  returning hits into accepted;
  return accepted is not null;
end;
$$;
revoke all on function public.consume_voice_daily_quota(uuid) from public, anon, authenticated;
grant execute on function public.consume_voice_daily_quota(uuid) to service_role;
