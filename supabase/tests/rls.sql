-- Run as postgres against a disposable Supabase database after migrations.
begin;

insert into auth.users (id, email) values
  ('10000000-0000-0000-0000-000000000001', 'seller@example.test'),
  ('10000000-0000-0000-0000-000000000002', 'buyer@example.test'),
  ('10000000-0000-0000-0000-000000000003', 'other@example.test'),
  ('10000000-0000-0000-0000-000000000004', 'admin@example.test');
update public.profiles set is_admin = true where id = '10000000-0000-0000-0000-000000000004';

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select public.submit_seller_verification_form('Test Shop', 'Artisan', 'Jaipur', 'pottery');
insert into public.products (shop_id, title_en, title_hi, category, price_inr, stock_count)
select id, 'Test Bowl', 'Test Bowl', 'pottery', 250, 1 from public.seller_profiles
where owner_user_id = auth.uid();

do $$
begin
  if (select count(*) from public.profiles where id = auth.uid()) <> 1 then
    raise exception 'Signup profile missing';
  end if;
  if (select count(*) from public.products where title_en = 'Test Bowl') <> 1 then
    raise exception 'Owner cannot see pending listing';
  end if;
  if exists (select 1 from public.public_catalog where title_en = 'Test Bowl') then
    raise exception 'Owner buyer feed leaked pending listing';
  end if;
  begin
    update public.profiles set is_admin = true where id = auth.uid();
    raise exception 'Profile privilege escalation allowed';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.seller_profiles set approval_status = 'approved' where owner_user_id = auth.uid();
    raise exception 'Seller self-approval allowed';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.products set moderation_status = 'approved' where title_en = 'Test Bowl';
    raise exception 'Product self-approval allowed';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.admin_review_seller((select id from public.seller_profiles where owner_user_id = auth.uid()), 'approved', null, now());
    raise exception 'Seller invoked admin RPC';
  exception when insufficient_privilege then null;
  end;
end;
$$;

reset role;
select set_config('test.shop', (select id::text from public.seller_profiles
  where owner_user_id = '10000000-0000-0000-0000-000000000001'), true);
select set_config('test.product', (select id::text from public.products
  where shop_id = current_setting('test.shop')::uuid), true);

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000004', true);
select public.admin_review_seller(current_setting('test.shop')::uuid, 'approved', null,
  (select verification_submitted_at from public.seller_profiles where id = current_setting('test.shop')::uuid));
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
do $$
begin
  if exists (select 1 from public.products where id = current_setting('test.product')::uuid) then
    raise exception 'Buyer sees pending product from approved seller';
  end if;
  begin
    perform public.place_order(gen_random_uuid(), jsonb_build_array(
      jsonb_build_object('product_id', current_setting('test.product'), 'quantity', 1)));
    raise exception 'Pending product purchased' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Product unavailable' then raise; end if;
  end;
end;
$$;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000004', true);
select public.admin_review_product(current_setting('test.product')::uuid, 'approved', null,
  (select review_revision from public.products where id = current_setting('test.product')::uuid));
reset role;
update public.seller_profiles set approval_status = 'suspended' where id = current_setting('test.shop')::uuid;
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
do $$
begin
  if exists (select 1 from public.products where id = current_setting('test.product')::uuid) then
    raise exception 'Buyer sees approved product from suspended seller';
  end if;
end;
$$;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000004', true);
reset role;
update public.seller_profiles set approval_status = 'approved' where id = current_setting('test.shop')::uuid;
set local role authenticated;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
do $$
declare
  product uuid := current_setting('test.product')::uuid;
  placed_order_id uuid;
  request_key uuid := gen_random_uuid();
  items jsonb := jsonb_build_array(jsonb_build_object('product_id', product, 'quantity', 1, 'price_inr', 1));
begin
  if not exists (select 1 from public.public_catalog where id = product) then
    raise exception 'Available product missing';
  end if;
  placed_order_id := (public.place_order(request_key, items)).id;
  if (public.place_order(request_key, items)).id <> placed_order_id then
    raise exception 'Order retry created a duplicate';
  end if;
  if (select count(*) from public.order_items i
      where i.order_id = placed_order_id and i.unit_price_inr = 250) <> 1 then
    raise exception 'Incorrect server-side price snapshot';
  end if;
  begin
    perform public.place_order(gen_random_uuid(), items);
    raise exception 'Oversold last unit' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Product unavailable' then raise; end if;
  end;
  if exists (select 1 from public.public_catalog where id = product) then
    raise exception 'Sold-out product still visible';
  end if;
  perform set_config('test.order', placed_order_id::text, true);
end;
$$;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
do $$
begin
  if exists (select 1 from public.orders where id = current_setting('test.order')::uuid)
    or exists (select 1 from public.order_items where order_id = current_setting('test.order')::uuid) then
    raise exception 'Unrelated buyer can read another buyer''s order';
  end if;
end;
$$;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
do $$
begin
  if not exists (select 1 from public.orders where id = current_setting('test.order')::uuid)
    or not exists (select 1 from public.order_items where order_id = current_setting('test.order')::uuid) then
    raise exception 'Seller cannot read own order and items';
  end if;
end;
$$;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
do $$
begin
  update public.profiles set preferred_language = 'mr' where id = auth.uid();
  if (select preferred_language from public.profiles where id = auth.uid()) <> 'mr' then
    raise exception 'Marathi language preference update failed';
  end if;
  begin
    update public.profiles set preferred_language = 'zz' where id = auth.uid();
    raise exception 'Unsupported language code persisted' using errcode = 'XX000';
  exception when check_violation then null;
  end;
  update public.profiles set preferred_language = 'en' where id = auth.uid();
end;
$$;

rollback;
