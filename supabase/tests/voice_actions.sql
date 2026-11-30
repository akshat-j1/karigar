begin;
insert into auth.users (id, email) values
  ('30000000-0000-0000-0000-000000000001', 'voice-owner@example.test'),
  ('30000000-0000-0000-0000-000000000002', 'voice-other@example.test');

set local role service_role;
select public.stage_voice_action(
  '30000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000010',
  'createShop', '{"name":"Voice studio","artisan":"Ravi"}', repeat('a',64)
);
select public.stage_voice_action(
  '30000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000011',
  'createShop', '{"name":"Voice studio revised","artisan":"Ravi","city":"Jaipur","craft":"Handloom","craftCategory":"textiles"}', repeat('b',64),
  '30000000-0000-0000-0000-000000000010'
);
do $$
begin
  for i in 1..12 loop
    if not public.consume_voice_limit('30000000-0000-0000-0000-000000000001','voice-transcribe') then
      raise exception 'Rate limit closed early';
    end if;
  end loop;
  if public.consume_voice_limit('30000000-0000-0000-0000-000000000001','voice-transcribe') then
    raise exception 'Rate limit failed';
  end if;
end;
$$;

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '30000000-0000-0000-0000-000000000002', true);
do $$
begin
  begin
    perform public.execute_voice_action('30000000-0000-0000-0000-000000000011',true,repeat('b',64));
    raise exception 'Other user executed action' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
  begin
    perform id from public.pending_actions;
    raise exception 'Authenticated user can read HMAC';
  exception when insufficient_privilege then null;
  end;
end;
$$;

select set_config('request.jwt.claim.sub', '30000000-0000-0000-0000-000000000001', true);
do $$
begin
  begin
    perform public.execute_voice_action('30000000-0000-0000-0000-000000000010',true,repeat('a',64));
    raise exception 'Superseded action executed' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
  perform public.execute_voice_action('30000000-0000-0000-0000-000000000011',true,repeat('b',64));
  if not exists (select 1 from public.seller_profiles where shop_name = 'Voice studio revised' and approval_status = 'pending') then
    raise exception 'Pending shop not created';
  end if;
  if not exists (select 1 from public.seller_profiles
    where shop_name = 'Voice studio revised' and city = 'Jaipur' and categories = array['textiles']) then
    raise exception 'Confirmed shop lost its city or craft';
  end if;
  begin
    perform public.execute_voice_action('30000000-0000-0000-0000-000000000011',true,repeat('b',64));
    raise exception 'Replay executed' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
end;
$$;
reset role;
set local role service_role;
select public.stage_voice_action(
  '30000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000012',
  'createProduct', '{"name":"Bowl","category":"pottery","description":"Clay","price":25,"quantity":2}', repeat('c',64)
);
reset role;
set local role authenticated;
do $$
begin
  begin
    perform public.execute_voice_action('30000000-0000-0000-0000-000000000012',true,repeat('d',64));
    raise exception 'Tampered signature executed' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
  perform public.execute_voice_action('30000000-0000-0000-0000-000000000012',true,repeat('c',64));
  if not exists (select 1 from public.products
    where title_en = 'Bowl' and price_inr = 25 and stock_count = 2 and moderation_status = 'pending_review') then
    raise exception 'Pending product with corrected values not created';
  end if;
  perform public.seller_delete_draft_product((
    select id from public.products where title_en = 'Bowl' limit 1
  ));
  if exists (select 1 from public.products where title_en = 'Bowl') then
    raise exception 'Pending draft product was not deleted';
  end if;
  if not exists(select 1 from public.saathi_audit_log
    where tool = 'deleteDraftProduct' and outcome = 'success') then
    raise exception 'Draft deletion did not leave an audit entry';
  end if;
end;
$$;

reset role;
insert into public.products(id, shop_id, title_en, title_hi, category, price_inr, stock_count, moderation_status)
select '30000000-0000-0000-0000-000000000020', id, 'Ordered bowl', 'Ordered bowl', 'pottery', 25, 3, 'approved'
from public.seller_profiles where owner_user_id = '30000000-0000-0000-0000-000000000001';
insert into public.orders(id, buyer_user_id, shop_id, seller_user_id, shop_name, idempotency_key, request_items, status)
select '30000000-0000-0000-0000-000000aabbcc', '30000000-0000-0000-0000-000000000002',
  id, owner_user_id, shop_name, gen_random_uuid(), '[]', 'packed'
from public.seller_profiles where owner_user_id = '30000000-0000-0000-0000-000000000001';

set local role service_role;
select public.stage_voice_action(
  '30000000-0000-0000-0000-000000000001', ('30000000-0000-0000-0000-00000000003' || n)::uuid,
  intent, payload, repeat('a',64)
) from (values
  (1, 'updateStock', '{"productId":"30000000-0000-0000-0000-000000000020","quantity":5}'::jsonb),
  (2, 'transitionOrder', '{"orderId":"30000000-0000-0000-0000-000000aabbcc","nextStatus":"shipped"}'),
  (3, 'recordReceivable', '{"customer":"Mira","amount":250}')
) as actions(n, intent, payload);
insert into public.saathi_audit_log(user_id, tool, payload_hash, outcome)
values ('30000000-0000-0000-0000-000000000001', 'verifySeller', repeat('b',64), 'refused');
reset role;

set local role anon;
do $$ begin
  if has_function_privilege('anon', 'public.seller_voice_order_reference(text)', 'EXECUTE')
    or has_function_privilege('anon', 'public.seller_delete_draft_product(uuid)', 'EXECUTE') then
    raise exception 'Anonymous access to seller RPCs';
  end if;
end $$;
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub', '30000000-0000-0000-0000-000000000002', true);
do $$ begin
  if exists (select 1 from public.seller_voice_order_reference('00aabbcc')) then
    raise exception 'Buyer looked up seller order for a mutation';
  end if;
  if exists (select 1 from public.saathi_audit_log) then
    raise exception 'Another account read the seller audit';
  end if;
  begin
    perform public.seller_delete_draft_product('30000000-0000-0000-0000-000000000020');
    raise exception 'Another account deleted a listing';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('request.jwt.claim.sub', '30000000-0000-0000-0000-000000000001', true);
do $$ begin
  if (select count(*) from public.seller_voice_order_reference('00aabbcc')) <> 1 then
    raise exception 'Seller code did not resolve to the owned order';
  end if;
  if exists (select 1 from public.seller_voice_order_reference('1')) then
    raise exception 'List position resolved to an order';
  end if;
  begin
    perform public.seller_delete_draft_product('30000000-0000-0000-0000-000000000020');
    raise exception 'Approved listing was deleted';
  exception when invalid_parameter_value then null;
  end;
  for n in 1..3 loop
    perform public.execute_voice_action(('30000000-0000-0000-0000-00000000003' || n)::uuid, true, repeat('a',64));
  end loop;
  if not exists (select 1 from public.products where title_en = 'Ordered bowl' and stock_count = 5)
    or not exists (select 1 from public.seller_voice_order_reference('00aabbcc') where status = 'shipped')
    or not exists (select 1 from public.khata_entries where customer_name = 'Mira' and amount_inr = 250 and direction = 'they_owe') then
    raise exception 'A confirmed stock, order or khata operation regressed';
  end if;
  if not exists (select 1 from public.saathi_audit_log where tool = 'transitionOrder' and outcome = 'success')
    or not exists (select 1 from public.saathi_audit_log where tool = 'verifySeller' and outcome = 'refused') then
    raise exception 'Expected action audit missing';
  end if;
  if has_table_privilege('authenticated', 'public.saathi_audit_log', 'INSERT') then
    raise exception 'Client can forge audit events';
  end if;
end $$;
reset role;

select public.stage_voice_action(
  '30000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000034',
  'recordPayment', jsonb_build_object('customer','Mira','amount',250,'khataId',
    (select id from public.khata_entries where customer_name = 'Mira')), repeat('a',64)
);
reset role;
set local role authenticated;
do $$ begin
  perform public.execute_voice_action('30000000-0000-0000-0000-000000000034', true, repeat('a',64));
  if not exists (select 1 from public.khata_entries where customer_name='Mira' and paid_at is not null) then
    raise exception 'Confirmed payment did not settle an existing receivable';
  end if;
end $$;
rollback;
