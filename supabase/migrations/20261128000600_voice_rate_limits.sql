create table public.voice_rate_limits (
  user_id uuid not null references public.profiles(id) on delete cascade,
  route text not null,
  window_start timestamptz not null,
  hits integer not null,
  primary key (user_id, route)
);
alter table public.voice_rate_limits enable row level security;
revoke all on public.voice_rate_limits from public, anon, authenticated;
grant select, insert, update on public.voice_rate_limits to service_role;

create function public.consume_voice_limit(p_user uuid, p_route text) returns boolean
language plpgsql security invoker set search_path = ''
as $$
declare
  bucket timestamptz := date_trunc('minute', statement_timestamp());
  accepted integer;
  cap integer := case p_route
    when 'voice-transcribe' then 12 when 'voice-interpret' then 24
    when 'actions-execute' then 16 when 'voice-speak' then 12
    when 'voice-capabilities' then 24 else 0 end;
begin
  if cap = 0 then return false; end if;
  insert into public.voice_rate_limits as limits (user_id, route, window_start, hits)
  values (p_user, p_route, bucket, 1)
  on conflict (user_id, route) do update
  set window_start = bucket,
      hits = case when limits.window_start < bucket then 1 else limits.hits + 1 end
  where limits.window_start < bucket or limits.hits < cap
  returning hits into accepted;
  return accepted is not null;
end;
$$;
revoke all on function public.consume_voice_limit(uuid, text) from public, anon, authenticated;
grant execute on function public.consume_voice_limit(uuid, text) to service_role;
