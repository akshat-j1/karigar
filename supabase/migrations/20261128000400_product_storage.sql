insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-media', 'product-media', false, 5242880,
  array['image/jpeg', 'image/png', 'image/webp']);

grant insert (product_id, object_path, aspect_ratio, sort_order, alt_text_en, alt_text_hi)
  on public.product_media to authenticated;

create policy media_visible_product_read on public.product_media for select to anon, authenticated
  using (exists (select 1 from public.products p where p.id = product_id));

create policy media_owner_insert on public.product_media for insert to authenticated
  with check (
    split_part(object_path, '/', 1) = (select auth.uid())::text
    and split_part(object_path, '/', 2) = product_id::text
    and split_part(object_path, '/', 3) <> ''
    and exists (
      select 1 from public.products p join public.seller_profiles s on s.id = p.shop_id
      where p.id = product_id and p.moderation_status in ('draft', 'pending_review')
        and s.owner_user_id = (select auth.uid())
    )
  );

create policy product_object_owner_read on storage.objects for select to authenticated
  using (bucket_id = 'product-media' and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.products p join public.seller_profiles s on s.id = p.shop_id
      where p.id::text = split_part(name, '/', 2) and s.owner_user_id = (select auth.uid())
    ));

create policy product_object_public_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'product-media' and exists (
    select 1 from public.product_media m join public.public_catalog p on p.id = m.product_id
    where m.object_path = name
  ));

create policy product_object_owner_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'product-media' and split_part(name, '/', 1) = (select auth.uid())::text
    and split_part(name, '/', 3) <> '' and exists (
      select 1 from public.products p join public.seller_profiles s on s.id = p.shop_id
      where p.id::text = split_part(name, '/', 2) and s.owner_user_id = (select auth.uid())
        and p.moderation_status in ('draft', 'pending_review')
    ));

create policy product_object_owner_cleanup on storage.objects for delete to authenticated
  using (bucket_id = 'product-media' and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.products p join public.seller_profiles s on s.id = p.shop_id
      where p.id::text = split_part(name, '/', 2) and s.owner_user_id = (select auth.uid())
    )
    and not exists (select 1 from public.product_media m where m.object_path = name));
