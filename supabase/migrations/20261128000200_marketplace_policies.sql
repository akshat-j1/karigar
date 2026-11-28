-- Restrict writes to the fields owned by the caller. Moderation and ownership
-- columns are deliberately excluded from the writable column lists.
revoke all on public.profiles, public.seller_profiles, public.products,
  public.product_media, public.saved_items, public.cart_items,
  public.orders, public.order_items from public, anon, authenticated;

grant select on public.profiles to authenticated;
grant update (display_name, preferred_language) on public.profiles to authenticated;
grant select on public.seller_profiles, public.products, public.product_media to anon, authenticated;
grant insert (owner_user_id, shop_name, artisan_name, description_en, description_hi,
  city, state, categories) on public.seller_profiles to authenticated;
grant update (shop_name, artisan_name, description_en, description_hi, city, state,
  categories) on public.seller_profiles to authenticated;
grant insert (shop_id, title_en, title_hi, description_en, description_hi, story_en,
  story_hi, category, price_inr, stock_count) on public.products to authenticated;
grant update (title_en, title_hi, description_en, description_hi, story_en, story_hi,
  category, price_inr, stock_count) on public.products to authenticated;
grant select, insert, delete on public.saved_items to authenticated;
grant select on public.cart_items, public.orders, public.order_items to authenticated;

create policy profile_read on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy profile_edit on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy shop_public_read on public.seller_profiles for select to anon, authenticated
  using (approval_status = 'approved');
create policy shop_owner_read on public.seller_profiles for select to authenticated
  using (owner_user_id = (select auth.uid()));
create policy shop_owner_insert on public.seller_profiles for insert to authenticated
  with check (owner_user_id = (select auth.uid()) and approval_status = 'pending');
create policy shop_owner_edit on public.seller_profiles for update to authenticated
  using (owner_user_id = (select auth.uid()))
  with check (owner_user_id = (select auth.uid()));

create policy product_public_read on public.products for select to anon, authenticated
  using (moderation_status = 'approved' and stock_count > 0 and exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.approval_status = 'approved'
  ));
create policy product_owner_read on public.products for select to authenticated
  using (exists (select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())));
create policy product_owner_insert on public.products for insert to authenticated
  with check (moderation_status = 'pending_review' and exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())
  ));
create policy product_owner_edit on public.products for update to authenticated
  using (exists (select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())))
  with check (exists (select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())));

-- Listing content must be reviewed again after edits. Inventory and pricing
-- changes use the existing listing approval.
create function public.queue_listing_edit() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if old.moderation_status in ('approved', 'rejected') and
    row(new.title_en, new.title_hi, new.description_en, new.description_hi,
      new.story_en, new.story_hi, new.category) is distinct from
    row(old.title_en, old.title_hi, old.description_en, old.description_hi,
      old.story_en, old.story_hi, old.category) then
    new.moderation_status := 'pending_review';
    new.review_outcome_reason := null;
  end if;
  return new;
end;
$$;
revoke all on function public.queue_listing_edit() from public, anon, authenticated;
create trigger queue_listing_edit before update on public.products
  for each row execute function public.queue_listing_edit();

create policy saved_owner_read on public.saved_items for select to authenticated
  using (user_id = (select auth.uid()));
create policy saved_owner_insert on public.saved_items for insert to authenticated
  with check (user_id = (select auth.uid()) and exists (
    select 1 from public.products p where p.id = product_id
  ));
create policy saved_owner_delete on public.saved_items for delete to authenticated
  using (user_id = (select auth.uid()));
create policy cart_owner_read on public.cart_items for select to authenticated
  using (user_id = (select auth.uid()));

create policy order_participant_read on public.orders for select to authenticated
  using ((select auth.uid()) in (buyer_user_id, seller_user_id));
create policy order_item_participant_read on public.order_items for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id));

-- Owners can read pending listings through the table. The buyer feed always
-- applies both public gates, including when the caller also owns a shop.
create view public.public_catalog with (security_invoker = true) as
select p.* from public.products p
join public.seller_profiles s on s.id = p.shop_id
where s.approval_status = 'approved' and p.moderation_status = 'approved'
  and p.stock_count > 0;
revoke all on public.public_catalog from public, anon, authenticated;
grant select on public.public_catalog to anon, authenticated;

create function public.review_shop(p_shop_id uuid, p_status text, p_reason text default null)
returns public.seller_profiles
language plpgsql security definer set search_path = ''
as $$
declare reviewed public.seller_profiles;
begin
  if auth.uid() is null or not exists (
    select 1 from public.profiles where id = auth.uid() and is_admin
  ) then
    raise exception 'Administrator required' using errcode = '42501';
  end if;
  update public.seller_profiles set approval_status = p_status, review_outcome_reason = p_reason
  where id = p_shop_id returning * into strict reviewed;
  return reviewed;
end;
$$;

create function public.review_product(p_product_id uuid, p_status text, p_reason text default null)
returns public.products
language plpgsql security definer set search_path = ''
as $$
declare reviewed public.products;
begin
  if auth.uid() is null or not exists (
    select 1 from public.profiles where id = auth.uid() and is_admin
  ) then
    raise exception 'Administrator required' using errcode = '42501';
  end if;
  update public.products set moderation_status = p_status, review_outcome_reason = p_reason
  where id = p_product_id returning * into strict reviewed;
  return reviewed;
end;
$$;
revoke all on function public.review_shop(uuid, text, text),
  public.review_product(uuid, text, text) from public, anon, authenticated;
grant execute on function public.review_shop(uuid, text, text),
  public.review_product(uuid, text, text) to authenticated;
