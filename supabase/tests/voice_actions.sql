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
  'createShop', '{"name":"Voice studio revised","artisan":"Ravi"}', repeat('b',64),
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
end;
$$;
rollback;
