-- Run against karigar-dev in a transaction and roll back cleanly.
begin;

insert into auth.users (id, email) values
  ('10000000-0000-0000-0000-000000000101', 'social_seller@karigar.example.com'),
  ('10000000-0000-0000-0000-000000000102', 'social_buyer@karigar.example.com'),
  ('10000000-0000-0000-0000-000000000103', 'social_other@karigar.example.com'),
  ('10000000-0000-0000-0000-000000000104', 'social_admin@karigar.example.com');
update public.profiles set is_admin = true where id = '10000000-0000-0000-0000-000000000104';

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000101', true);
select public.submit_seller_verification_form('Social Pottery', 'Meera', 'Jaipur', 'pottery');

reset role;
select set_config(
  'test.social_shop',
  (select id::text from public.seller_profiles where owner_user_id = '10000000-0000-0000-0000-000000000101'),
  true
);

-- 1. Pending shop cannot publish a story.
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000101', true);
do $$
begin
  begin
    insert into public.social_posts (shop_id, author_user_id, caption_en, caption_hi, media_path, is_local_asset)
    values (
      current_setting('test.social_shop')::uuid,
      auth.uid(),
      'Pending shop story',
      'लंबित कहानी',
      'diyas',
      true
    );
    raise exception 'Pending seller inserted social post' using errcode = 'XX000';
  exception when insufficient_privilege then null;
  end;
end;
$$;

-- 2. Buyer cannot follow a pending shop.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000102', true);
do $$
begin
  begin
    insert into public.follows (user_id, shop_id)
    values (auth.uid(), current_setting('test.social_shop')::uuid);
    raise exception 'Buyer followed pending shop' using errcode = 'XX000';
  exception when insufficient_privilege then null;
  end;
end;
$$;

-- 3. Approve shop and verify story creation, cross-tenant rejection, and follow counts.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000104', true);
select public.admin_review_seller(
  current_setting('test.social_shop')::uuid,
  'approved',
  null,
  (select verification_submitted_at from public.seller_profiles where id = current_setting('test.social_shop')::uuid)
);

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000101', true);
do $$
begin
  -- Cross-user storage path must be rejected even for approved sellers.
  begin
    insert into public.social_posts (shop_id, author_user_id, caption_en, caption_hi, media_path, is_local_asset)
    values (
      current_setting('test.social_shop')::uuid,
      auth.uid(),
      'Hijack attempt',
      'चोरी प्रयास',
      '10000000-0000-0000-0000-000000000103/prod/photo.jpg',
      false
    );
    raise exception 'Cross-tenant media_path allowed' using errcode = 'XX000';
  exception when insufficient_privilege then null;
  end;
end;
$$;

insert into public.social_posts (shop_id, author_user_id, caption_en, caption_hi, media_path, is_local_asset)
values (
  current_setting('test.social_shop')::uuid,
  auth.uid(),
  'Morning terracotta kiln firing',
  'सुबह मिट्टी के दीयों की भट्टी',
  'diyas',
  true
);

-- Other user cannot write a story into someone else's shop.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000103', true);
do $$
begin
  begin
    insert into public.social_posts (shop_id, author_user_id, caption_en, caption_hi, media_path, is_local_asset)
    values (
      current_setting('test.social_shop')::uuid,
      auth.uid(),
      'Spoofed shop post',
      'नकली पोस्ट',
      'diyas',
      true
    );
    raise exception 'Cross-tenant social post allowed' using errcode = 'XX000';
  exception when insufficient_privilege then null;
  end;
end;
$$;

-- 4. Buyer can read approved story, follow approved shop, and cannot read other users' follow rows.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000102', true);
insert into public.follows (user_id, shop_id)
values (auth.uid(), current_setting('test.social_shop')::uuid);

do $$
begin
  if (select count(*) from public.social_posts where shop_id = current_setting('test.social_shop')::uuid) <> 1 then
    raise exception 'Buyer could not read approved shop story';
  end if;
  if (select follower_count from public.shop_follower_counts(array[current_setting('test.social_shop')::uuid])) <> 1 then
    raise exception 'Follower count mismatch';
  end if;
  begin
    insert into public.follows (user_id, shop_id)
    values ('10000000-0000-0000-0000-000000000103', current_setting('test.social_shop')::uuid);
    raise exception 'Spoofed follower user_id allowed' using errcode = 'XX000';
  exception when insufficient_privilege then null;
  end;
end;
$$;

-- Other user sees 0 rows in public.follows (private per follower) while aggregate RPC returns 1.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000103', true);
do $$
begin
  if exists (select 1 from public.follows where shop_id = current_setting('test.social_shop')::uuid) then
    raise exception 'Follow rows leaked to another user';
  end if;
  if (select follower_count from public.shop_follower_counts(array[current_setting('test.social_shop')::uuid])) <> 1 then
    raise exception 'Other user could not read approved follower count';
  end if;
end;
$$;

-- 5. Suspending the shop hides its story from buyers and owner public feeds, and hides its follower count immediately.
reset role;
update public.seller_profiles set approval_status = 'suspended' where id = current_setting('test.social_shop')::uuid;

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000102', true);
do $$
begin
  if exists (select 1 from public.public_social_posts where shop_id = current_setting('test.social_shop')::uuid) then
    raise exception 'Suspended shop story still visible to buyer';
  end if;
  if exists (select 1 from public.shop_follower_counts(array[current_setting('test.social_shop')::uuid])) then
    raise exception 'Suspended shop follower count still visible';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000101', true);
do $$
begin
  if exists (select 1 from public.public_social_posts where shop_id = current_setting('test.social_shop')::uuid) then
    raise exception 'Owner buyer feed leaked suspended shop story';
  end if;
end;
$$;

rollback;
