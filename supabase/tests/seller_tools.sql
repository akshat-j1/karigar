begin;
reset role;
insert into auth.users (id,email) values
 ('40000000-0000-0000-0000-000000000001','tools-seller@example.test'),
 ('40000000-0000-0000-0000-000000000002','tools-buyer@example.test'),
 ('40000000-0000-0000-0000-000000000003','tools-admin@example.test');
update public.profiles set is_admin = true where id = '40000000-0000-0000-0000-000000000003';
insert into public.seller_profiles (id,owner_user_id,shop_name,artisan_name)
values ('40000000-0000-0000-0000-000000000010','40000000-0000-0000-0000-000000000001','Tools Shop','Ravi');
insert into public.products(id,shop_id,title_en,title_hi,category,price_inr,stock_count)
values ('40000000-0000-0000-0000-000000000020','40000000-0000-0000-0000-000000000010','Tools Bowl','कटोरा','pottery',250,1);

set local role authenticated;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000001',true);
select public.submit_seller_verification_form('Tools Shop','Ravi','Jaipur','pottery');
insert into storage.objects(bucket_id,name)
values ('product-media','40000000-0000-0000-0000-000000000001/40000000-0000-0000-0000-000000000020/bowl.jpg');
insert into public.product_media(product_id, object_path)
values ('40000000-0000-0000-0000-000000000020',
 '40000000-0000-0000-0000-000000000001/40000000-0000-0000-0000-000000000020/bowl.jpg');
update public.products set story_hi='Revised story' where title_en='Tools Bowl';
do $$
begin
  begin
    insert into public.product_media(product_id, object_path)
    values ('40000000-0000-0000-0000-000000000020',
      '40000000-0000-0000-0000-000000000001/40000000-0000-0000-0000-000000000020/missing.jpg');
    raise exception 'Product attached an absent draft object';
  exception when invalid_parameter_value then null; end;
  begin
    perform public.admin_review_seller('40000000-0000-0000-0000-000000000010','approved',null,now());
    raise exception 'Seller self-approved';
  exception when insufficient_privilege then null; end;
  begin
    update public.seller_profiles set city = 'Changed' where owner_user_id = auth.uid();
    raise exception 'Seller edited submitted details';
  exception when invalid_parameter_value then null; end;
end;
$$;

select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000003',true);
do $$
begin
  if not exists (select 1 from storage.objects where name like '40000000-%/bowl.jpg') then
    raise exception 'Admin cannot review private draft';
  end if;
  begin
    perform public.review_shop('40000000-0000-0000-0000-000000000010','approved');
    raise exception 'Legacy review still executable';
  exception when insufficient_privilege then null; end;
  begin
    perform public.admin_review_seller('40000000-0000-0000-0000-000000000010','approved',null,now() - interval '1 minute');
    raise exception 'Stale seller submission approved' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Seller submission changed' then raise; end if;
  end;
  perform public.admin_review_seller('40000000-0000-0000-0000-000000000010','approved',null,
    (select verification_submitted_at from public.seller_profiles where shop_name='Tools Shop'));
  if (select moderation_status from public.products where title_en='Tools Bowl') <> 'pending_review'
    or exists (select 1 from public.public_catalog where title_en='Tools Bowl') then
    raise exception 'Seller approval changed product visibility';
  end if;
  begin
    perform public.admin_review_product('40000000-0000-0000-0000-000000000020','approved',null,1);
    raise exception 'Stale product revision approved' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Product revision changed' then raise; end if;
  end;
  perform public.admin_review_product('40000000-0000-0000-0000-000000000020','approved',null,
    (select review_revision from public.products where title_en='Tools Bowl'));
  if (select count(*) from public.moderation_events where admin_user_id=auth.uid()) <> 2 then
    raise exception 'Moderation events missing';
  end if;
end;
$$;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000002',true);
do $$
declare
  order_id uuid;
begin
  if not exists(select 1 from public.public_catalog where title_en='Tools Bowl') then
    raise exception 'Listing not public after both reviews';
  end if;
  order_id := (public.place_order(gen_random_uuid(),
    '[{"product_id":"40000000-0000-0000-0000-000000000020","quantity":1}]')).id;
  perform set_config('test.tools_order', order_id::text, true);
  if exists(select 1 from public.public_catalog where title_en='Tools Bowl') then
    raise exception 'Sold-out listing still public';
  end if;
  begin
    perform public.seller_transition_order(order_id,'confirmed');
    raise exception 'Buyer transitioned seller order';
  exception when insufficient_privilege then null; end;
  begin
    perform public.seller_set_stock('40000000-0000-0000-0000-000000000020',10);
    raise exception 'Buyer edited seller stock';
  exception when insufficient_privilege then null; end;
end;
$$;

select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000001',true);
do $$
declare
  order_id uuid := current_setting('test.tools_order')::uuid;
begin
  begin
    perform public.seller_transition_order(order_id,'shipped');
    raise exception 'Order skipped intermediate states';
  exception when invalid_parameter_value then null; end;
  perform public.seller_transition_order(order_id,'confirmed');
  perform public.seller_transition_order(order_id,'packed');
  perform public.seller_transition_order(order_id,'shipped');
  perform public.seller_transition_order(order_id,'delivered');
  begin
    perform public.seller_transition_order(order_id,'cancelled');
    raise exception 'Delivered order cancelled';
  exception when invalid_parameter_value then null; end;
  if (public.seller_earnings('40000000-0000-0000-0000-000000000010')->>'today')::int <> 250 then
    raise exception 'Wrong delivered earnings';
  end if;
  perform public.seller_set_stock('40000000-0000-0000-0000-000000000020',1);
end;
$$;

select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000002',true);
select set_config('test.cancel_order', (public.place_order(gen_random_uuid(),
  '[{"product_id":"40000000-0000-0000-0000-000000000020","quantity":1}]')).id::text, true);
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000001',true);
do $$
declare
  cancel_id uuid := current_setting('test.cancel_order')::uuid;
  khata_id uuid;
  totals jsonb;
begin
  begin
    update public.products set stock_count=100000 where title_en='Tools Bowl';
    raise exception 'Direct stock write left no room for cancellation';
  exception when invalid_parameter_value then null; end;
  perform public.seller_transition_order(cancel_id,'cancelled');
  begin
    perform public.seller_transition_order(cancel_id,'cancelled');
    raise exception 'Duplicate cancellation';
  exception when invalid_parameter_value then null; end;
  if (select stock_count from public.products where title_en='Tools Bowl') <> 1 then
    raise exception 'Cancelled stock not restored exactly once';
  end if;
  totals := public.seller_earnings('40000000-0000-0000-0000-000000000010');
  if totals <> '{"today":250,"seven_days":250,"thirty_days":250}'::jsonb then
    raise exception 'Cancelled order included in totals';
  end if;
  insert into public.khata_entries(shop_id,customer_name,amount_inr,direction)
  values ('40000000-0000-0000-0000-000000000010','Sample customer',1200,'they_owe')
  returning id into khata_id;
  perform public.seller_mark_khata_paid(khata_id,'40000000-0000-0000-0000-000000000010');
  if (select direction from public.khata_entries where id=khata_id) <> 'paid' then
    raise exception 'Khata settlement did not persist';
  end if;
end;
$$;

reset role;
with fixtures as (
  select gen_random_uuid() as id, days_ago, amount
  from (values (3,150),(10,75),(35,900)) as amounts(days_ago, amount)
), archived as (
  insert into public.orders(id,buyer_user_id,shop_id,seller_user_id,shop_name,idempotency_key,request_items,status,placed_at)
  select id,'40000000-0000-0000-0000-000000000002','40000000-0000-0000-0000-000000000010',
    '40000000-0000-0000-0000-000000000001','Tools Shop',gen_random_uuid(),'[]','delivered',
    now() - make_interval(days => days_ago)
  from fixtures returning id
)
insert into public.order_items(order_id,product_id,shop_id,seller_user_id,shop_name,
  product_title_en,product_title_hi,unit_price_inr,quantity)
select f.id,'40000000-0000-0000-0000-000000000020','40000000-0000-0000-0000-000000000010',
  '40000000-0000-0000-0000-000000000001','Tools Shop','Archived fixture','कटोरा',f.amount,1
from fixtures f join archived a on a.id = f.id;

set local role authenticated;
do $$
begin
  if public.seller_earnings('40000000-0000-0000-0000-000000000010')
    <> '{"today":250,"seven_days":400,"thirty_days":475}'::jsonb then
    raise exception 'Incorrect earnings windows';
  end if;
end;
$$;
reset role;
set local role service_role;
select public.stage_voice_action(
 '40000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000021',
 'updateStock','{"productId":"40000000-0000-0000-0000-000000000020","quantity":10}',repeat('e',64));
select public.stage_voice_action(
 '40000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000022',
 'recordReceivable','{"customer":"Sample two","amount":25}',repeat('f',64));
reset role;
set local role authenticated;
select public.execute_voice_action('40000000-0000-0000-0000-000000000021',true,repeat('e',64));
select public.execute_voice_action('40000000-0000-0000-0000-000000000022',true,repeat('f',64));
select set_config('test.receivable_id',public.seller_find_khata_receivable('Sample two',25)::text,true);
reset role;
set local role service_role;
select public.stage_voice_action(
 '40000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000023',
 'recordPayment', jsonb_build_object('customer','Sample two','amount',25,'khataId',current_setting('test.receivable_id')),repeat('a',64));
select public.stage_voice_action(
 '40000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000024',
 'recordPayment', jsonb_build_object('customer','Sample two','amount',25,'khataId',current_setting('test.receivable_id')),repeat('b',64));
reset role;
set local role authenticated;
select public.execute_voice_action('40000000-0000-0000-0000-000000000023',true,repeat('a',64));
do $$
begin
  if (select count(*) from public.khata_entries where customer_name='Sample two' and amount_inr=25 and direction='paid') <> 1
    or exists(select 1 from public.khata_entries where customer_name='Sample two' and direction='they_owe')
    or (select stock_count from public.products where title_en='Tools Bowl') <> 10 then
    raise exception 'Voice business actions not applied';
  end if;
end;
$$;

insert into public.khata_entries(shop_id,customer_name,amount_inr,direction)
values ('40000000-0000-0000-0000-000000000010','Sample two',25,'they_owe');
do $$
begin
  begin
    perform public.execute_voice_action('40000000-0000-0000-0000-000000000024',true,repeat('b',64));
    raise exception 'Stale confirmation settled a replacement entry';
  exception when no_data_found then null; end;
  if public.seller_find_khata_receivable('Sample two',25) is null then
    raise exception 'Replacement entry no longer outstanding';
  end if;
  insert into public.khata_entries(shop_id,customer_name,amount_inr,direction)
  values ('40000000-0000-0000-0000-000000000010','sample two',25,'they_owe');
  if public.seller_find_khata_receivable('Sample two',25) is not null then
    raise exception 'Ambiguous receivable resolved to one entry';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000002',true);
do $$
begin
  if public.seller_find_khata_receivable('Sample two',25) is not null or
     exists (select 1 from public.khata_entries) or exists (select 1 from public.moderation_events) then
    raise exception 'Buyer can read restricted records';
  end if;
  begin
    insert into public.khata_entries(shop_id,customer_name,amount_inr,direction)
    values ('40000000-0000-0000-0000-000000000010','Other',25,'paid');
    raise exception 'Buyer wrote khata';
  exception when insufficient_privilege then null; end;
  begin
    perform public.seller_earnings('40000000-0000-0000-0000-000000000010');
    raise exception 'Buyer read seller earnings';
  exception when insufficient_privilege then null; end;
end;
$$;
reset role;
select set_config('request.jwt.claim.sub','',true);
insert into auth.users (id,email) values
 ('40000000-0000-0000-0000-000000000004','product-first@example.test');
set local role authenticated;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000004',true);
select set_config('test.pending_shop',(public.submit_seller_verification_form(
  'Product First','Ravi','Jaipur','pottery')).id::text,true);
with listing as (
  insert into public.products(shop_id,title_en,title_hi,category,price_inr,stock_count)
  values (current_setting('test.pending_shop')::uuid,'Product First Bowl','Bowl','pottery',250,1)
  returning id
)
select set_config('test.product_first',id::text,true) from listing;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000003',true);
select public.admin_review_product(current_setting('test.product_first')::uuid,'approved',null,0);
do $$
begin
  if (select approval_status from public.seller_profiles where id=current_setting('test.pending_shop')::uuid) <> 'pending' then
    raise exception 'Product approval unexpectedly approved the pending seller';
  end if;
end;
$$;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000002',true);
do $$
begin
  if exists(select 1 from public.public_catalog where title_en='Product First Bowl') then
    raise exception 'Product approval exposed the pending seller';
  end if;
end;
$$;
reset role;
insert into public.khata_entries(id,shop_id,customer_name,amount_inr,direction,created_at)
values ('40000000-0000-0000-0000-000000000047','40000000-0000-0000-0000-000000000010',
  'Last month sample', 200, 'they_owe', now() - interval '40 days');
set local role authenticated;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000001',true);
do $$
declare before_summary jsonb := public.seller_money_summary('month'); after_summary jsonb;
begin
  perform public.seller_mark_khata_paid('40000000-0000-0000-0000-000000000047',
    '40000000-0000-0000-0000-000000000010');
  after_summary := public.seller_money_summary('month');
  if (after_summary->>'received')::int - (before_summary->>'received')::int <> 200
    or (before_summary->>'outstanding')::int - (after_summary->>'outstanding')::int <> 200 then
    raise exception 'Current receipt omitted a settlement of an older receivable';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claim.sub','',true);
insert into auth.users (id,email) values
 ('40000000-0000-0000-0000-000000000005','other-tools-seller@example.test');
insert into public.seller_profiles (id,owner_user_id,shop_name,artisan_name)
values ('40000000-0000-0000-0000-000000000015','40000000-0000-0000-0000-000000000005','Other Shop','Other');
set local role authenticated;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000005',true);
do $$
begin
  if public.seller_orders_summary('month')->>'orders' <> '0'
    or public.seller_sales_summary('month')->>'salesValue' <> '0'
    or public.seller_money_summary('month')->>'received' <> '0'
    or public.seller_money_summary('month')->>'outstanding' <> '0'
    or public.seller_low_stock(5) <> '[]'::jsonb
    or public.seller_top_products('month',5) <> '[]'::jsonb
  then raise exception 'Seller B saw or received no-data output incorrectly'; end if;
end;
$$;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000002',true);
do $$
begin
  if public.seller_orders_summary('month')->>'orders' <> '0'
    or public.seller_sales_summary('month')->>'salesValue' <> '0'
    or public.seller_money_summary('month')->>'received' <> '0'
    or public.seller_money_summary('month')->>'outstanding' <> '0'
    or public.seller_low_stock(5) <> '[]'::jsonb
  or public.seller_top_products('month',5) <> '[]'::jsonb
  then raise exception 'Buyer received seller private data'; end if;
end;
$$;
reset role;
set local role anon;
do $$
declare name text;
begin
  foreach name in array array[
    'seller_orders_summary(text)', 'seller_sales_summary(text)', 'seller_money_summary(text)',
    'seller_low_stock(integer)', 'seller_top_products(text,integer)'
  ] loop
    if has_function_privilege(current_user, 'public.' || name, 'EXECUTE') then
      raise exception 'Anonymous caller can invoke %', name;
    end if;
  end loop;
end;
$$;
rollback;
