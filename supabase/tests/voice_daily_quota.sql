begin;
insert into auth.users (id, email) values
  ('72000000-0000-0000-0000-000000000001', 'quota-owner@example.test'),
  ('72000000-0000-0000-0000-000000000002', 'quota-admin@example.test');
update public.profiles set is_admin = true where id = '72000000-0000-0000-0000-000000000002';

set local role service_role;
do $$ begin
  for i in 1..120 loop
    if not public.consume_voice_daily_quota('72000000-0000-0000-0000-000000000001') then
      raise exception 'Daily quota exhausted early';
    end if;
  end loop;
  if public.consume_voice_daily_quota('72000000-0000-0000-0000-000000000001')
    or not public.consume_voice_daily_quota('72000000-0000-0000-0000-000000000002') then
    raise exception 'Quota should be capped and user-specific';
  end if;
end $$;
update public.voice_daily_quota set usage_date = usage_date - 1
where user_id = '72000000-0000-0000-0000-000000000001';
do $$ begin
  if not public.consume_voice_daily_quota('72000000-0000-0000-0000-000000000001') then
    raise exception 'Quota did not reset on a new day';
  end if;
end $$;
insert into public.ai_usage_events (user_id, task_id, stage, provider, model, input_path, latency_ms, ok)
values ('72000000-0000-0000-0000-000000000001','72000000-0000-0000-0000-000000000003','stt','fixture','fixture','sarvam_mic',1,true);
do $$ begin
  begin
    insert into public.ai_usage_events (user_id, task_id, stage, provider, model, input_path, latency_ms, ok)
    values ('72000000-0000-0000-0000-000000000001','72000000-0000-0000-0000-000000000003','llm','fixture','fixture','unknown_keyboard',1,true);
    raise exception 'Invalid input_path accepted';
  exception when check_violation then null;
  end;
end $$;
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '72000000-0000-0000-0000-000000000001', true);
do $$ begin
  if has_table_privilege(current_user, 'public.ai_usage_events', 'SELECT, INSERT, UPDATE, DELETE')
    or has_table_privilege(current_user, 'public.voice_daily_quota', 'SELECT, INSERT, UPDATE, DELETE')
    or has_function_privilege(current_user, 'public.consume_voice_daily_quota(uuid)', 'EXECUTE') then
    raise exception 'Client privilege leaked';
  end if;
  begin
    perform public.ai_task_summary('72000000-0000-0000-0000-000000000003');
    raise exception 'Non-admin can read telemetry';
  exception when insufficient_privilege then null;
  end;
end $$;
select set_config('request.jwt.claim.sub', '72000000-0000-0000-0000-000000000002', true);
do $$
declare
  summary jsonb := public.ai_task_summary('72000000-0000-0000-0000-000000000003');
begin
  if jsonb_array_length(summary->'events') <> 1
    or summary->>'taskId' <> '72000000-0000-0000-0000-000000000003'
    or not ((summary->'events'->0) ?& array[
      'stage','provider','model','inputTokens','outputTokens','audioSeconds',
      'chars','latencyMs','ok','createdAt','inputPath'
    ])
    or summary->'events'->0->>'inputPath' <> 'sarvam_mic' then
    raise exception 'Admin summary did not read the fixture usage event inputPath';
  end if;
end $$;
reset role;

set local role anon;
do $$ begin
  if has_function_privilege(current_user, 'public.ai_task_summary(uuid)', 'EXECUTE')
    or has_table_privilege(current_user, 'public.ai_usage_events', 'SELECT, INSERT, UPDATE, DELETE')
    or has_function_privilege(current_user, 'public.consume_voice_daily_quota(uuid)', 'EXECUTE') then
    raise exception 'Anonymous voice telemetry access';
  end if;
end $$;
rollback;
