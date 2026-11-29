-- Storage API integration also needs the local or hosted Supabase stack.
begin;
insert into auth.users (id, email) values
  ('20000000-0000-0000-0000-000000000001', 'media-seller@example.test'),
  ('20000000-0000-0000-0000-000000000002', 'media-buyer@example.test');
insert into public.seller_profiles (id, owner_user_id, shop_name, artisan_name)
values ('20000000-0000-0000-0000-000000000010',
  '20000000-0000-0000-0000-000000000001', 'Media Shop', 'Artisan');
insert into public.products (id, shop_id, title_en, title_hi, category, price_inr, stock_count)
values ('20000000-0000-0000-0000-000000000020',
  '20000000-0000-0000-0000-000000000010', 'Media Bowl', 'Media Bowl', 'pottery', 250, 1);
insert into public.products (id, shop_id, title_en, title_hi, category, price_inr, stock_count)
values ('20000000-0000-0000-0000-000000000021',
  '20000000-0000-0000-0000-000000000010', 'Draft Bowl', 'Draft Bowl', 'pottery', 250, 1);
select set_config('test.object_path',
  '20000000-0000-0000-0000-000000000001/20000000-0000-0000-0000-000000000020/image.png', true);
select set_config('test.draft_path',
  '20000000-0000-0000-0000-000000000001/20000000-0000-0000-0000-000000000021/draft.png', true);
set local role authenticated;
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000001', true);
insert into storage.objects (bucket_id, name) values ('product-media', current_setting('test.object_path'));
insert into public.product_media (product_id, object_path)
values ('20000000-0000-0000-0000-000000000020', current_setting('test.object_path'));
insert into storage.objects (bucket_id, name) values ('product-media', current_setting('test.draft_path'));
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000002', true);
do $$
begin
  if exists (select 1 from storage.objects where name = current_setting('test.object_path'))
    or exists (select 1 from public.product_media where object_path = current_setting('test.object_path')) then
    raise exception 'Buyer can see media for pending product';
  end if;
  begin
    insert into storage.objects (bucket_id, name) values ('product-media',
      '20000000-0000-0000-0000-000000000002/20000000-0000-0000-0000-000000000020/other.png');
    raise exception 'Buyer can upload to another seller product';
  exception when insufficient_privilege then null;
  end;
end;
$$;
reset role;
update public.seller_profiles set approval_status = 'approved'
  where id = '20000000-0000-0000-0000-000000000010';
update public.products set moderation_status = 'approved'
  where id = '20000000-0000-0000-0000-000000000020';
set local role authenticated;
do $$
begin
  if not exists (select 1 from storage.objects where name = current_setting('test.object_path'))
    or not exists (select 1 from public.product_media where object_path = current_setting('test.object_path')) then
    raise exception 'Buyer cannot see approved listing media';
  end if;
end;
$$;
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000001', true);
select public.seller_delete_draft_product('20000000-0000-0000-0000-000000000021');
select public.seller_delete_draft_product('20000000-0000-0000-0000-000000000021');
do $$ begin
  if public.seller_draft_photo_paths('20000000-0000-0000-0000-000000000021')
    is distinct from array[current_setting('test.draft_path')] then
    raise exception 'Draft owner could not discover queued object';
  end if;
  begin
    perform public.seller_finish_draft_photo_cleanup('20000000-0000-0000-0000-000000000021');
    raise exception 'Cleanup completed before object removal';
  exception when object_not_in_prerequisite_state then null;
  end;
end $$;
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000002', true);
do $$ begin
  if cardinality(public.seller_draft_photo_paths('20000000-0000-0000-0000-000000000021')) <> 0 then
    raise exception 'Another account listed queued draft media';
  end if;
  delete from storage.objects where name = current_setting('test.draft_path');
  if found then raise exception 'Another account removed queued draft media'; end if;
end $$;
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000001', true);
do $$ begin
  -- Emulate the caller and RLS checks used by the real Storage API.
  delete from storage.objects where name = current_setting('test.draft_path');
  if not found then raise exception 'Owner cannot remove queued draft media'; end if;
  perform public.seller_finish_draft_photo_cleanup('20000000-0000-0000-0000-000000000021');
  if exists (select 1 from public.draft_photo_cleanup) then
    raise exception 'Completed cleanup still queued';
  end if;
end $$;
rollback;
