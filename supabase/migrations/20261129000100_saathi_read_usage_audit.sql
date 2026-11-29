create table public.saathi_audit_log (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  task_id uuid,
  tool text not null,
  payload_hash text not null,
  outcome text not null check (outcome in ('success','cancelled','refused','error')),
  error_code text,
  created_at timestamptz not null default now()
);
alter table public.saathi_audit_log enable row level security;
create policy saathi_audit_owner_read on public.saathi_audit_log for select to authenticated
  using (user_id = (select auth.uid()) or public.is_market_admin());
revoke all on public.saathi_audit_log from public, anon, authenticated;
grant select on public.saathi_audit_log to authenticated;

create table public.ai_usage_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  task_id uuid,
  stage text not null check (stage in ('stt','llm','tts','vision')),
  provider text not null,
  model text,
  input_tokens bigint not null default 0,
  output_tokens bigint not null default 0,
  audio_seconds numeric,
  chars bigint not null default 0,
  latency_ms bigint not null,
  ok boolean not null,
  created_at timestamptz not null default now()
);
alter table public.ai_usage_events enable row level security;
revoke all on public.ai_usage_events from public, anon, authenticated;

create function public.cancel_pending_voice_action(p_id uuid) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare caller uuid := auth.uid();
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  update public.pending_actions set superseded_at = now()
  where id = p_id and user_id = caller and used_at is null and superseded_at is null;
  return found;
end;
$$;
revoke all on function public.cancel_pending_voice_action(uuid) from public, anon, authenticated;
grant execute on function public.cancel_pending_voice_action(uuid) to authenticated;

create function public.seller_orders_summary(p_period text default 'today') returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare caller uuid := auth.uid(); shop uuid; start_at timestamptz;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select id into shop from public.seller_profiles where owner_user_id = caller limit 1;
  if shop is null then return jsonb_build_object('orders',0,'period',p_period); end if;
  start_at := case p_period
    when 'month' then date_trunc('month', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
    when 'week' then now() - interval '7 days'
    else date_trunc('day', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
  end;
  return jsonb_build_object('orders', (
    select count(*)::int from public.orders
    where shop_id = shop and seller_user_id = caller
      and placed_at >= start_at and status <> 'cancelled'
  ), 'period', p_period);
end;
$$;
revoke all on function public.seller_orders_summary(text) from public, anon, authenticated;
grant execute on function public.seller_orders_summary(text) to authenticated;

create function public.seller_sales_summary(p_period text default 'today') returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare caller uuid := auth.uid(); shop uuid; start_at timestamptz; totals jsonb;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select id into shop from public.seller_profiles where owner_user_id = caller limit 1;
  if shop is null then return jsonb_build_object('orders',0,'salesValue',0,'period',p_period); end if;
  start_at := case p_period
    when 'month' then date_trunc('month', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
    when 'week' then now() - interval '7 days'
    else date_trunc('day', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
  end;
  select jsonb_build_object(
    'orders', count(distinct o.id)::int,
    'salesValue', coalesce(sum(i.unit_price_inr::bigint * i.quantity),0),
    'period', p_period
  ) into totals
  from public.orders o join public.order_items i on i.order_id = o.id
  where o.shop_id = shop and o.seller_user_id = caller
    and o.placed_at >= start_at and o.status <> 'cancelled';
  return totals;
end;
$$;
revoke all on function public.seller_sales_summary(text) from public, anon, authenticated;
grant execute on function public.seller_sales_summary(text) to authenticated;

create function public.seller_money_summary(p_period text default 'today') returns jsonb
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
      where shop_id = shop and direction = 'paid' and created_at >= start_at),0),
    'outstanding', coalesce((select sum(amount_inr) from public.khata_entries
      where shop_id = shop and direction = 'they_owe'),0),
    'period', p_period
  );
end;
$$;
revoke all on function public.seller_money_summary(text) from public, anon, authenticated;
grant execute on function public.seller_money_summary(text) to authenticated;

create function public.seller_low_stock(p_threshold integer default 5) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare caller uuid := auth.uid();
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_threshold < 0 or p_threshold > 100000 then
    raise exception 'Invalid stock threshold' using errcode = '22023';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('productId',p.id,'title',p.title_en,
      'stock',p.stock_count) order by p.stock_count, p.title_en)
    from public.products p join public.seller_profiles s on s.id = p.shop_id
    where s.owner_user_id = caller and p.stock_count <= p_threshold
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.seller_low_stock(integer) from public, anon, authenticated;
grant execute on function public.seller_low_stock(integer) to authenticated;

create function public.seller_top_products(p_period text default 'month', p_limit integer default 5) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare caller uuid := auth.uid(); shop uuid; start_at timestamptz;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_limit < 1 or p_limit > 20 then raise exception 'Invalid limit' using errcode = '22023'; end if;
  select id into shop from public.seller_profiles where owner_user_id = caller limit 1;
  if shop is null then return '[]'::jsonb; end if;
  start_at := case p_period
    when 'week' then now() - interval '7 days'
    when 'month' then date_trunc('month', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata'
    else now() - interval '30 days'
  end;
  return coalesce((
    select jsonb_agg(row_to_json(t) order by t.quantity desc)
    from (
      select i.product_id as "productId", i.product_title_en as title,
        sum(i.quantity)::int as quantity,
        sum(i.unit_price_inr::bigint * i.quantity)::bigint as "salesValue"
      from public.orders o join public.order_items i on i.order_id = o.id
      where o.shop_id = shop and o.seller_user_id = caller
        and o.placed_at >= start_at and o.status <> 'cancelled'
      group by i.product_id, i.product_title_en
      order by quantity desc
      limit p_limit
    ) t
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.seller_top_products(text, integer) from public, anon, authenticated;
grant execute on function public.seller_top_products(text, integer) to authenticated;

create function public.ai_task_summary(p_task_id uuid) returns jsonb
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
      'latencyMs',latency_ms,'ok',ok,'createdAt',created_at
    ) order by created_at) from public.ai_usage_events where task_id=p_task_id),'[]'::jsonb)
  );
end;
$$;
revoke all on function public.ai_task_summary(uuid) from public, anon, authenticated;
grant execute on function public.ai_task_summary(uuid) to authenticated;
