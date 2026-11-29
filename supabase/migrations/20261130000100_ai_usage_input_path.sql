alter table public.ai_usage_events
  add column if not exists input_path text
  check (input_path in ('sarvam_mic', 'typed_or_flow'));

create or replace function public.ai_task_summary(p_task_id uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare caller uuid := auth.uid();
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if not public.is_market_admin() then raise exception 'Admin only' using errcode = '42501'; end if;
  return jsonb_build_object(
    'taskId', p_task_id,
    'events', coalesce((select jsonb_agg(jsonb_build_object(
      'stage',stage,'provider',provider,'model',model,'inputTokens',input_tokens,
      'outputTokens',output_tokens,'audioSeconds',audio_seconds,'chars',chars,
      'inputPath',input_path,'latencyMs',latency_ms,'ok',ok,'createdAt',created_at
    ) order by created_at) from public.ai_usage_events where task_id=p_task_id),'[]'::jsonb)
  );
end;
$$;
