begin;

insert into auth.users (id, email) values
  ('31000000-0000-0000-0000-000000000001', 'price-owner@example.test'),
  ('31000000-0000-0000-0000-000000000002', 'price-other@example.test');
insert into public.seller_profiles(id, owner_user_id, shop_name, artisan_name)
values ('31000000-0000-0000-0000-000000000010',
        '31000000-0000-0000-0000-000000000001', 'Price shop', 'Ravi');
insert into public.products(id, shop_id, title_en, title_hi, category, price_inr, stock_count)
values ('31000000-0000-0000-0000-000000000020',
        '31000000-0000-0000-0000-000000000010', 'Bowl', 'Bowl', 'pottery', 25, 2);

set local role service_role;
select public.stage_voice_action(
  '31000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000030',
  'updateProductPrice', '{"productId":"31000000-0000-0000-0000-000000000020","price":250}', repeat('a',64));
select public.stage_voice_action(
  '31000000-0000-0000-0000-000000000002', '31000000-0000-0000-0000-000000000031',
  'updateProductPrice', '{"productId":"31000000-0000-0000-0000-000000000020","price":400}', repeat('b',64));
select public.stage_voice_action(
  '31000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000032',
  'updateProductPrice', '{"productId":"31000000-0000-0000-0000-000000000020","price":10000001}', repeat('c',64));
select public.stage_voice_action(
  '31000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000033',
  'updateProductPrice', '{"productId":"31000000-0000-0000-0000-000000000020","price":500}', repeat('d',64));

reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', '31000000-0000-0000-0000-000000000002', true);
do $$
begin
  begin
    perform public.execute_voice_action('31000000-0000-0000-0000-000000000031', true, repeat('b',64));
    raise exception 'Another seller updated the price';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('request.jwt.claim.sub', '31000000-0000-0000-0000-000000000001', true);
do $$
begin
  perform public.execute_voice_action('31000000-0000-0000-0000-000000000033', false, repeat('d',64));
  if not exists (select 1 from public.products where id = '31000000-0000-0000-0000-000000000020' and price_inr = 25)
    or exists (select 1 from public.saathi_audit_log) then
    raise exception 'Staging or cancellation caused a write';
  end if;
  begin
    perform public.execute_voice_action('31000000-0000-0000-0000-000000000032', true, repeat('c',64));
    raise exception 'Out-of-bounds price accepted';
  exception when invalid_parameter_value then null;
  end;
  if (public.execute_voice_action('31000000-0000-0000-0000-000000000030', true, repeat('a',64))->>'entityId')
    is distinct from '31000000-0000-0000-0000-000000000020' then
    raise exception 'Confirmation did not identify the updated product';
  end if;
  if not exists (select 1 from public.products where id = '31000000-0000-0000-0000-000000000020'
    and price_inr = 250 and stock_count = 2 and moderation_status = 'pending_review') then
    raise exception 'Price did not change independently of stock and moderation';
  end if;
  begin
    perform public.execute_voice_action('31000000-0000-0000-0000-000000000030', true, repeat('a',64));
    raise exception 'Replay succeeded' using errcode = 'XX000';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
  if (select count(*) from public.saathi_audit_log
      where task_id = '31000000-0000-0000-0000-000000000030'
        and tool = 'updateProductPrice' and outcome = 'confirmed') <> 1 then
    raise exception 'Expected a single durable confirmation audit event';
  end if;
end $$;

select set_config('request.jwt.claim.sub', '31000000-0000-0000-0000-000000000002', true);
do $$
begin
  if exists (select 1 from public.saathi_audit_log) then
    raise exception 'Other seller can read the audit event';
  end if;
end $$;
rollback;
