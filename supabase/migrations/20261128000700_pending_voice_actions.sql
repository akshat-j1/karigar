create table public.pending_actions (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  intent text not null check (intent in ('createShop', 'createProduct')),
  payload jsonb not null,
  hmac text check (hmac is null or hmac ~ '^[0-9a-f]{64}$'),
  expires_at timestamptz not null default (now() + interval '5 minutes'),
  used_at timestamptz,
  superseded_at timestamptz
);
alter table public.pending_actions enable row level security;
revoke all on public.pending_actions from public, anon, authenticated;
grant select, insert, update, delete on public.pending_actions to service_role;
create index pending_actions_by_user on public.pending_actions(user_id, expires_at);

create function public.stage_voice_action(
  p_user uuid, p_id uuid, p_intent text, p_payload jsonb, p_hmac text, p_previous uuid default null
) returns boolean
language plpgsql security invoker set search_path = ''
as $$
begin
  if p_previous is not null then
    update public.pending_actions set superseded_at = now()
    where id = p_previous and user_id = p_user and expires_at > now()
      and used_at is null and superseded_at is null;
    if not found then return false; end if;
  end if;
  delete from public.pending_actions where user_id = p_user and expires_at <= now();
  insert into public.pending_actions(id, user_id, intent, payload, hmac)
  values (p_id, p_user, p_intent, p_payload, p_hmac);
  return true;
end;
$$;
revoke all on function public.stage_voice_action(uuid, uuid, text, jsonb, text, uuid) from public, anon, authenticated;
grant execute on function public.stage_voice_action(uuid, uuid, text, jsonb, text, uuid) to service_role;

create function public.execute_voice_action(p_id uuid, p_decision boolean, p_hmac text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  pending public.pending_actions;
  shop uuid;
  created uuid;
  price bigint;
  quantity bigint;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select * into pending from public.pending_actions
  where id = p_id and user_id = caller and hmac = p_hmac and p_decision is not null
    and used_at is null and superseded_at is null and expires_at > now()
  for update;
  if not found then raise exception 'Action unavailable'; end if;
  if p_decision then
    if pending.intent = 'createShop' then
      insert into public.seller_profiles(owner_user_id, shop_name, artisan_name)
      values (caller, pending.payload->>'name', pending.payload->>'artisan') returning id into created;
    else
      select id into strict shop from public.seller_profiles where owner_user_id = caller;
      price := (pending.payload->>'price')::bigint;
      quantity := (pending.payload->>'quantity')::bigint;
      if price is null or not (price between 1 and 10000000)
        or quantity is null or not (quantity between 0 and 100000) then
        raise exception 'Invalid price or quantity' using errcode = '22023';
      end if;
      insert into public.products(shop_id, title_en, title_hi, description_en, description_hi, category, price_inr, stock_count)
      values (shop, pending.payload->>'name', pending.payload->>'name',
        pending.payload->>'description', pending.payload->>'description',
        pending.payload->>'category', price, quantity) returning id into created;
    end if;
  end if;
  update public.pending_actions set used_at = now() where id = pending.id;
  return jsonb_build_object('kind', case when p_decision then 'confirmationReply' else 'cancelled' end,
    'intent', pending.intent, 'entityId', created);
end;
$$;
revoke all on function public.execute_voice_action(uuid, boolean, text) from public, anon, authenticated;
grant execute on function public.execute_voice_action(uuid, boolean, text) to authenticated;
