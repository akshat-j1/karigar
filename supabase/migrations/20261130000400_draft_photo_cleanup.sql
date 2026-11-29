create table public.draft_photo_cleanup (
  product_id uuid primary key,
  owner_user_id uuid not null references public.profiles(id) on delete cascade
);
alter table public.draft_photo_cleanup enable row level security;
revoke all on public.draft_photo_cleanup from public, anon, authenticated;
grant select on public.draft_photo_cleanup to authenticated;
create policy draft_photo_cleanup_owner on public.draft_photo_cleanup
  for select to authenticated using (owner_user_id = (select auth.uid()));

create policy draft_photo_cleanup_read on storage.objects for select to authenticated
  using (bucket_id = 'product-media'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (select 1 from public.draft_photo_cleanup q
      where q.owner_user_id = (select auth.uid())
        and q.product_id::text = split_part(name, '/', 2)));

create policy draft_photo_cleanup_delete on storage.objects for delete to authenticated
  using (bucket_id = 'product-media'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (select 1 from public.draft_photo_cleanup q
      where q.owner_user_id = (select auth.uid())
        and q.product_id::text = split_part(name, '/', 2)));

create or replace function public.seller_delete_draft_product(p_product_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  target_status text;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select p.moderation_status into target_status
  from public.products p
  join public.seller_profiles s on s.id = p.shop_id
  where p.id = p_product_id and s.owner_user_id = caller
  for update of p;
  if not found then
    if exists (select 1 from public.draft_photo_cleanup
      where product_id = p_product_id and owner_user_id = caller) then return; end if;
    raise exception 'Product not found' using errcode = '42501';
  end if;
  if target_status not in ('draft', 'pending_review', 'rejected') then
    raise exception 'Only unpublished listings can be deleted' using errcode = '22023';
  end if;
  if exists (select 1 from public.order_items where product_id = p_product_id) then
    raise exception 'Ordered listing cannot be deleted' using errcode = '22023';
  end if;
  insert into public.draft_photo_cleanup (product_id, owner_user_id)
  values (p_product_id, caller);
  delete from public.cart_items where product_id = p_product_id;
  delete from public.saved_items where product_id = p_product_id;
  delete from public.product_media where product_id = p_product_id;
  delete from public.products where id = p_product_id;
  insert into public.saathi_audit_log (user_id, tool, payload_hash, outcome)
  values (caller, 'deleteDraftProduct',
    encode(sha256(convert_to(p_product_id::text, 'UTF8')), 'hex'), 'success');
end;
$$;

create function public.seller_draft_photo_paths(p_product_id uuid) returns text[]
language plpgsql stable security invoker set search_path = ''
as $$
declare caller uuid := auth.uid();
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  return array(select o.name from storage.objects o
    join public.draft_photo_cleanup q on q.product_id = p_product_id and q.owner_user_id = caller
    where o.bucket_id = 'product-media'
      and split_part(o.name, '/', 1) = caller::text
      and split_part(o.name, '/', 2) = p_product_id::text
    order by o.name);
end;
$$;

create function public.seller_finish_draft_photo_cleanup(p_product_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare caller uuid := auth.uid();
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if exists (select 1 from storage.objects o where o.bucket_id = 'product-media'
    and split_part(o.name, '/', 1) = caller::text
    and split_part(o.name, '/', 2) = p_product_id::text) then
    raise exception 'Draft photos still need cleanup' using errcode = '55000';
  end if;
  delete from public.draft_photo_cleanup where product_id = p_product_id and owner_user_id = caller;
end;
$$;

revoke all on function public.seller_draft_photo_paths(uuid) from public, anon, authenticated;
revoke all on function public.seller_finish_draft_photo_cleanup(uuid) from public, anon, authenticated;
grant execute on function public.seller_draft_photo_paths(uuid) to authenticated;
grant execute on function public.seller_finish_draft_photo_cleanup(uuid) to authenticated;
