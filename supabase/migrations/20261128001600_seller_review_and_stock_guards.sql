-- Existing clients lose the unversioned moderation entrypoints.
revoke execute on function public.review_shop(uuid,text,text), public.review_product(uuid,text,text),
  public.admin_review_seller(uuid,text,text), public.admin_review_product(uuid,text,text),
  public.submit_seller_verification(uuid) from authenticated;

create function public.freeze_submitted_seller_details() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if (old.approval_status = 'approved' or
      (old.approval_status = 'pending' and old.verification_submitted_at is not null))
    and row(old.shop_name, old.artisan_name, old.city, old.categories)
      is distinct from row(new.shop_name, new.artisan_name, new.city, new.categories) then
    raise exception 'Submitted verification details are locked' using errcode = '22023';
  end if;
  return new;
end;
$$;
create trigger protect_seller_submission before update of shop_name, artisan_name, city, categories on public.seller_profiles
for each row execute function public.freeze_submitted_seller_details();

create function public.submit_seller_verification_form(
  p_shop_name text, p_artisan_name text, p_city text, p_category text
) returns public.seller_profiles
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  saved public.seller_profiles;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_city is null or length(btrim(p_city)) not between 1 and 120
    or p_category is null or p_category not in ('pottery','textiles','decor') then
    raise exception 'Invalid seller details' using errcode = '22023';
  end if;
  insert into public.seller_profiles as s
    (owner_user_id,shop_name,artisan_name,city,categories,verification_submitted_at)
  values (caller,btrim(p_shop_name),btrim(p_artisan_name),btrim(p_city),array[p_category],clock_timestamp())
  on conflict (owner_user_id) do update
  set shop_name = excluded.shop_name, artisan_name = excluded.artisan_name, city = excluded.city,
    categories = excluded.categories, verification_submitted_at = excluded.verification_submitted_at,
    approval_status = 'pending', review_outcome_reason = null
  where s.approval_status = 'rejected' or (s.approval_status = 'pending' and s.verification_submitted_at is null)
  returning * into saved;
  if not found then raise exception 'Shop cannot be submitted'; end if;
  return saved;
end;
$$;
revoke all on function public.submit_seller_verification_form(text,text,text,text) from public, anon, authenticated;
grant execute on function public.submit_seller_verification_form(text,text,text,text) to authenticated;

alter table public.products add column review_revision bigint not null default 0;

create function public.rev_product_edit() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if row(new.title_en,new.title_hi,new.description_en,new.description_hi,new.story_en,new.story_hi,new.category,new.price_inr)
    is distinct from row(old.title_en,old.title_hi,old.description_en,old.description_hi,old.story_en,old.story_hi,old.category,old.price_inr) then
    new.review_revision := old.review_revision + 1;
  end if;
  return new;
end;
$$;
create trigger product_review_revision before update of title_en,title_hi,description_en,description_hi,story_en,story_hi,category,price_inr on public.products
for each row execute function public.rev_product_edit();

create function public.rev_draft_media() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  update public.products p set review_revision = p.review_revision + 1
  from public.seller_profiles s
  where p.id = new.product_id and s.id = p.shop_id and s.owner_user_id = auth.uid()
    and p.moderation_status in ('draft','pending_review');
  if not found then raise exception 'Draft media requires an owned pending product' using errcode = '42501'; end if;
  if not exists (select 1 from storage.objects
    where bucket_id = 'product-media' and name = new.object_path) then
    raise exception 'Draft media object missing' using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke all on function public.rev_draft_media() from public, anon, authenticated;
create trigger product_photo_review_revision before insert on public.product_media
for each row execute function public.rev_draft_media();

create function public.admin_review_seller(p_shop_id uuid, p_status text, p_reason text, p_expected_submission timestamptz)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_market_admin() then raise exception 'Administrator required' using errcode = '42501'; end if;
  if p_status is null or p_status not in ('approved','rejected') or length(coalesce(p_reason,'')) > 300
    or (p_status = 'rejected' and nullif(btrim(p_reason),'') is null)
  then raise exception 'Invalid review decision' using errcode = '22023'; end if;
  update public.seller_profiles set approval_status = p_status, review_outcome_reason = nullif(btrim(p_reason),'')
  where id = p_shop_id and approval_status = 'pending' and verification_submitted_at = p_expected_submission;
  if not found then raise exception 'Seller submission changed'; end if;
end;
$$;

create function public.admin_review_product(p_product_id uuid, p_status text, p_reason text, p_expected_revision bigint)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_market_admin() then raise exception 'Administrator required' using errcode = '42501'; end if;
  if p_status is null or p_status not in ('approved','rejected') or length(coalesce(p_reason,'')) > 300
    or (p_status = 'rejected' and nullif(btrim(p_reason),'') is null)
  then raise exception 'Invalid review decision' using errcode = '22023'; end if;
  update public.products set moderation_status = p_status, review_outcome_reason = nullif(btrim(p_reason),'')
  where id = p_product_id and moderation_status = 'pending_review' and review_revision = p_expected_revision
    and (p_status = 'rejected' or not exists (
      select 1 from public.product_media m where m.product_id = p_product_id
        and not exists (select 1 from storage.objects o where o.bucket_id = 'product-media' and o.name = m.object_path)
    ));
  if not found then raise exception 'Product revision changed'; end if;
end;
$$;
revoke all on function public.admin_review_seller(uuid,text,text,timestamptz),
  public.admin_review_product(uuid,text,text,bigint) from public, anon, authenticated;
grant execute on function public.admin_review_seller(uuid,text,text,timestamptz),
  public.admin_review_product(uuid,text,text,bigint) to authenticated;

create index stock_reservations_by_product on public.order_items(product_id, order_id);

create function public.check_seller_stock_budget() returns trigger
language plpgsql set search_path = ''
as $$
declare
  reserved bigint;
begin
  select coalesce(sum(i.quantity), 0) into reserved
  from public.order_items i join public.orders o on o.id = i.order_id
  where i.product_id = new.id and o.status not in ('cancelled', 'delivered');
  if new.stock_count::bigint + reserved > 100000 then
    raise exception 'Stock and outstanding orders exceed 100000 units' using errcode = '22023';
  end if;
  return new;
end;
$$;
create trigger limit_seller_stock before insert or update of stock_count on public.products
for each row execute function public.check_seller_stock_budget();

create or replace function public.seller_transition_order(p_order_id uuid, p_status text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  current_order public.orders;
  line record;
begin
  if caller is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select o.* into current_order from public.orders o
  join public.seller_profiles s on s.id = o.shop_id and s.owner_user_id = caller
  where o.id = p_order_id and o.seller_user_id = caller for update of o;
  if not found then raise exception 'Order not found' using errcode = '42501'; end if;
  if p_status is null or not (case current_order.status
    when 'demo_placed' then p_status in ('confirmed','cancelled')
    when 'pending' then p_status in ('confirmed','cancelled')
    when 'confirmed' then p_status in ('packed','cancelled')
    when 'packed' then p_status in ('shipped','cancelled')
    when 'shipped' then p_status in ('delivered','cancelled')
    else false end)
  then raise exception 'Invalid status transition' using errcode = '22023'; end if;
  update public.orders set status = p_status where id = p_order_id;
  if p_status = 'cancelled' then
    for line in select product_id, sum(quantity) as quantity from public.order_items
      where order_id = current_order.id and shop_id = current_order.shop_id
      group by product_id order by product_id
    loop
      update public.products set stock_count = stock_count + line.quantity
      where id = line.product_id and shop_id = current_order.shop_id;
    end loop;
  end if;
end;
$$;
