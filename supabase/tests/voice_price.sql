begin;

insert into auth.users (id, email) values
  ('71000000-0000-0000-0000-000000000001', 'price-owner@example.test'),
  ('71000000-0000-0000-0000-000000000002', 'price-seller@example.test'),
  ('71000000-0000-0000-0000-000000000003', 'price-buyer@example.test'),
  ('71000000-0000-0000-0000-000000000004', 'price-admin@example.test');
update public.profiles set is_admin = true where id = '71000000-0000-0000-0000-000000000004';
insert into public.seller_profiles (id, owner_user_id, shop_name, artisan_name) values
  ('71000000-0000-0000-0000-000000000011', '71000000-0000-0000-0000-000000000001', 'Price studio', 'Mira'),
  ('71000000-0000-0000-0000-000000000012', '71000000-0000-0000-0000-000000000002', 'Other studio', 'Ravi');
insert into public.products (id, shop_id, title_en, title_hi, category, price_inr, stock_count, moderation_status)
values ('71000000-0000-0000-0000-000000000021', '71000000-0000-0000-0000-000000000011',
  'Bowl', 'कटोरा', 'pottery', 250, 7, 'approved');

set local role service_role;
select public.stage_voice_action(
  ('71000000-0000-0000-0000-00000000000' || case when n = 4 then 2 else 1 end)::uuid,
  ('71000000-0000-0000-0000-00000000003' || n)::uuid,
  'updateProductPrice', jsonb_build_object('productId', '71000000-0000-0000-0000-000000000021',
    'price', case n when 2 then 0 when 3 then 10000001 else 300 end), repeat('a',64))
from generate_series(1, 6) as n;
update public.pending_actions set expires_at = now() - interval '1 second'
where id = '71000000-0000-0000-0000-000000000036';
select public.stage_voice_action(
  '71000000-0000-0000-0000-000000000001', '71000000-0000-0000-0000-000000000037',
  'editShopName', '{"name":"Renamed studio"}', repeat('b',64)
);
reset role;

set local role anon;
do $$ begin
  begin
    perform public.execute_voice_action('71000000-0000-0000-0000-000000000031',true,repeat('a',64));
    raise exception 'Anonymous execution accepted';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

set local role authenticated;
do $$
declare actor int;
begin
  for actor in 2..4 loop
    perform set_config('request.jwt.claim.sub', '71000000-0000-0000-0000-00000000000' || actor, true);
    begin
      perform public.execute_voice_action('71000000-0000-0000-0000-000000000031',true,repeat('a',64));
      raise exception 'Another account used the proposal';
    exception when raise_exception then
      if sqlerrm <> 'Action unavailable' then raise; end if;
    end;
  end loop;
  perform set_config('request.jwt.claim.sub', '71000000-0000-0000-0000-000000000002', true);
  begin
    perform public.execute_voice_action('71000000-0000-0000-0000-000000000034',true,repeat('a',64));
    raise exception 'Seller updated another shop';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('request.jwt.claim.sub', '71000000-0000-0000-0000-000000000001', true);
do $$
declare n int;
begin
  for n in 2..3 loop
    begin
      perform public.execute_voice_action(('71000000-0000-0000-0000-00000000003' || n)::uuid,true,repeat('a',64));
      raise exception 'Out-of-range price accepted';
    exception when invalid_parameter_value then null;
    end;
  end loop;
  begin
    perform public.execute_voice_action('71000000-0000-0000-0000-000000000036',true,repeat('a',64));
    raise exception 'Expired action accepted';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
  perform public.execute_voice_action('71000000-0000-0000-0000-000000000035',false,repeat('a',64));
  perform public.execute_voice_action('71000000-0000-0000-0000-000000000031',true,repeat('a',64));
  perform public.execute_voice_action('71000000-0000-0000-0000-000000000037',true,repeat('b',64));
  if not exists(select 1 from public.seller_profiles where shop_name = 'Renamed studio' and approval_status = 'pending') then
    raise exception 'Rename did not preserve shop approval';
  end if;
  if not exists(select 1 from public.products where id = '71000000-0000-0000-0000-000000000021'
    and price_inr = 300 and stock_count = 7 and moderation_status = 'approved') then
    raise exception 'Price, stock or moderation state incorrect';
  end if;
  if (select count(*) from public.saathi_audit_log where tool = 'updateProductPrice'
    and outcome in ('success','cancelled')) <> 2 then
    raise exception 'Missing confirmation audit';
  end if;
  begin
    perform public.execute_voice_action('71000000-0000-0000-0000-000000000031',true,repeat('a',64));
    raise exception 'Replay accepted';
  exception when raise_exception then
    if sqlerrm <> 'Action unavailable' then raise; end if;
  end;
end $$;

select set_config('request.jwt.claim.sub', '71000000-0000-0000-0000-000000000002', true);
do $$ begin
  if exists(select 1 from public.saathi_audit_log) then raise exception 'Cross-seller audit read'; end if;
end $$;
rollback;
