create function public.is_market_admin() returns boolean
language sql stable security definer set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1 from public.profiles where id = auth.uid() and is_admin
  );
$$;
revoke all on function public.is_market_admin() from public, anon, authenticated;
grant execute on function public.is_market_admin() to authenticated;
create policy admin_shop_read on public.seller_profiles for select to authenticated using ((select public.is_market_admin()));
create policy admin_product_read on public.products for select to authenticated using ((select public.is_market_admin()));
create policy admin_draft_media_read on storage.objects for select to authenticated
  using (bucket_id = 'product-media' and (select public.is_market_admin()) and exists (
    select 1 from public.product_media m where m.object_path = name
  ));

create table public.moderation_events (
  id uuid primary key default gen_random_uuid(),
  admin_user_id uuid not null references public.profiles(id),
  target_kind text not null check (target_kind in ('seller','product')),
  target_id uuid not null,
  previous_status text not null,
  status text not null,
  reason text,
  created_at timestamptz not null default now()
);
alter table public.moderation_events enable row level security;
revoke all on public.moderation_events from public, anon, authenticated;
grant select on public.moderation_events to authenticated;
create policy admin_moderation_events_read on public.moderation_events
  for select to authenticated using ((select public.is_market_admin()));

create function public.audit_moderation_change() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  before_status text;
  after_status text;
begin
  if auth.uid() is null or not public.is_market_admin() then return new; end if;
  before_status := to_jsonb(old)->>tg_argv[1];
  after_status := to_jsonb(new)->>tg_argv[1];
  if before_status is distinct from after_status or old.review_outcome_reason is distinct from new.review_outcome_reason then
    insert into public.moderation_events(admin_user_id, target_kind, target_id, previous_status, status, reason)
    values (auth.uid(), tg_argv[0], new.id, before_status, after_status, new.review_outcome_reason);
  end if;
  return new;
end;
$$;
revoke all on function public.audit_moderation_change() from public, anon, authenticated;
create trigger audit_seller_moderation after update of approval_status, review_outcome_reason on public.seller_profiles
  for each row execute function public.audit_moderation_change('seller','approval_status');
create trigger audit_product_moderation after update of moderation_status, review_outcome_reason on public.products
  for each row execute function public.audit_moderation_change('product','moderation_status');

create function public.admin_review_seller(p_shop_id uuid, p_status text, p_reason text default null)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_market_admin() then raise exception 'Administrator required' using errcode = '42501'; end if;
  if p_status is null or p_status not in ('approved','rejected')
    or length(coalesce(p_reason,'')) > 300 or (p_status = 'rejected' and nullif(btrim(p_reason),'') is null)
  then raise exception 'Invalid review decision' using errcode = '22023'; end if;
  update public.seller_profiles set approval_status = p_status, review_outcome_reason = nullif(btrim(p_reason),'')
  where id = p_shop_id and approval_status = 'pending' and verification_submitted_at is not null;
  if not found then raise exception 'Seller is not pending'; end if;
end;
$$;

create function public.admin_review_product(p_product_id uuid, p_status text, p_reason text default null)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_market_admin() then raise exception 'Administrator required' using errcode = '42501'; end if;
  if p_status is null or p_status not in ('approved','rejected')
    or length(coalesce(p_reason,'')) > 300 or (p_status = 'rejected' and nullif(btrim(p_reason),'') is null)
  then raise exception 'Invalid review decision' using errcode = '22023'; end if;
  update public.products set moderation_status = p_status, review_outcome_reason = nullif(btrim(p_reason),'')
  where id = p_product_id and moderation_status = 'pending_review';
  if not found then raise exception 'Product is not pending'; end if;
end;
$$;
revoke all on function public.admin_review_seller(uuid,text,text), public.admin_review_product(uuid,text,text)
  from public, anon, authenticated;
grant execute on function public.admin_review_seller(uuid,text,text), public.admin_review_product(uuid,text,text) to authenticated;
