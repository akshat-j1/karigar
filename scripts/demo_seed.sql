-- Repeatable, idempotent demo seed for karigar-dev ONLY.
-- Targets strictly accounts ending with '@demo.karigar.example.com'.
-- Run via ./scripts/demo_karigar_dev.sh seed after registering the auth users.

do $$
declare
  admin_uid uuid;
  buyer_uid uuid;
  fresh_seller_uid uuid;
  pottery_seller_uid uuid;
  textile_seller_uid uuid;

  pottery_shop_id uuid := 'd6000000-0000-0000-0000-000000000101';
  textile_shop_id uuid := 'd6000000-0000-0000-0000-000000000102';

  prod_diya_id uuid := 'd6000000-0000-0000-0000-000000000201';
  prod_planter_id uuid := 'd6000000-0000-0000-0000-000000000202';
  prod_kulhad_pending_id uuid := 'd6000000-0000-0000-0000-000000000203';
  prod_stole_id uuid := 'd6000000-0000-0000-0000-000000000204';

  post_pottery_id uuid := 'd6000000-0000-0000-0000-000000000301';
  post_textile_id uuid := 'd6000000-0000-0000-0000-000000000302';

  sample_order_id uuid := 'd6000000-0000-0000-0000-000000000401';
  sample_order_key uuid := 'd6000000-0000-0000-0000-000000000402';
  sample_khata_id uuid := 'd6000000-0000-0000-0000-000000000501';
begin
  select id into admin_uid from auth.users where email = 'demo-admin@demo.karigar.example.com';
  select id into buyer_uid from auth.users where email = 'demo-buyer@demo.karigar.example.com';
  select id into fresh_seller_uid from auth.users where email = 'demo-seller-fresh@demo.karigar.example.com';
  select id into pottery_seller_uid from auth.users where email = 'demo-seller-pottery@demo.karigar.example.com';
  select id into textile_seller_uid from auth.users where email = 'demo-seller-textiles@demo.karigar.example.com';

  if admin_uid is null or buyer_uid is null or fresh_seller_uid is null
    or pottery_seller_uid is null or textile_seller_uid is null then
    raise exception 'Missing @demo.karigar.example.com auth users. Run ./scripts/demo_karigar_dev.sh seed first.';
  end if;

  -- Profiles: promote synthetic demo admin and label synthetic profiles cleanly.
  update public.profiles
  set display_name = 'Karigar Demo Admin', is_admin = true, preferred_language = 'en'
  where id = admin_uid;

  update public.profiles
  set display_name = 'Aarav Demo Buyer', is_admin = false, preferred_language = 'en'
  where id = buyer_uid;

  update public.profiles
  set display_name = 'Raj Demo Artisan', is_admin = false, preferred_language = 'hi'
  where id = fresh_seller_uid;

  update public.profiles
  set display_name = 'Meera Kumhar (Demo)', is_admin = false, preferred_language = 'hi'
  where id = pottery_seller_uid;

  update public.profiles
  set display_name = 'Raju Bunkar (Demo)', is_admin = false, preferred_language = 'en'
  where id = textile_seller_uid;

  -- Clearly labeled synthetic artisan shops (approved for Buyer discovery & multi-shop cart).
  insert into public.seller_profiles (
    id, owner_user_id, shop_name, artisan_name, description_en, description_hi,
    city, state, categories, approval_status, verification_submitted_at
  ) values (
    pottery_shop_id,
    pottery_seller_uid,
    'Sample Studio — Meera Terracotta',
    'Meera Kumhar',
    'Synthetic sample pottery workshop for Karigar demonstrations.',
    'कारीगर डेमो के लिए सिंथेटिक मिट्टी कला कार्यशाला।',
    'Jaipur',
    'Rajasthan',
    array['pottery'],
    'approved',
    now() - interval '2 days'
  ) on conflict (owner_user_id) do nothing;

  insert into public.seller_profiles (
    id, owner_user_id, shop_name, artisan_name, description_en, description_hi,
    city, state, categories, approval_status, verification_submitted_at
  ) values (
    textile_shop_id,
    textile_seller_uid,
    'Sample Studio — Loom & Dye Collective',
    'Raju Bunkar',
    'Synthetic sample handloom collective for multi-shop cart demonstrations.',
    'मल्टी-शॉप कार्ट डेमो के लिए सिंथेटिक हैंडलूम समूह।',
    'Varanasi',
    'Uttar Pradesh',
    array['textiles'],
    'approved',
    now() - interval '2 days'
  ) on conflict (owner_user_id) do nothing;

  -- Two approved pottery listings + one pending_review listing + one approved textile listing.
  insert into public.products (
    id, shop_id, title_en, title_hi, description_en, description_hi,
    story_en, story_hi, category, price_inr, stock_count, moderation_status
  ) values
  (
    prod_diya_id,
    pottery_shop_id,
    'Sample Craft — Terracotta Diya Set',
    'सैंपल उत्पाद — मिट्टी के दीये सेट',
    'Synthetic demo set of 6 hand-thrown festive clay lamps.',
    'डेमो के लिए हाथ से बने 6 मिट्टी के दीयों का सैंपल सेट।',
    'Kiln-fired red clay sculpted in our demo studio.',
    'डेमो स्टूडियो की भट्टी में पकी लाल मिट्टी से तैयार।',
    'pottery',
    450,
    12,
    'approved'
  ),
  (
    prod_planter_id,
    pottery_shop_id,
    'Sample Craft — Blue Glaze Planter',
    'सैंपल उत्पाद — नीला ग्लेज़ गमला',
    'Synthetic demo glazed ceramic pot for indoor greens.',
    'डेमो के लिए चमकदार नीला सिरेमिक गमला।',
    'Mineral cobalt wash fired twice for durability.',
    'टिकाऊपन के लिए दो बार पकाई गई मिनरल ग्लेज़।',
    'decor',
    780,
    8,
    'approved'
  ),
  (
    prod_kulhad_pending_id,
    pottery_shop_id,
    'Sample Craft — Painted Kulhad Set (Pending Review)',
    'सैंपल उत्पाद — रंगीन कुल्हड़ सेट (समीक्षा शेष)',
    'Synthetic pending-review listing that stays hidden until admin approval.',
    'समीक्षा में लंबित सैंपल उत्पाद जो मंज़ूरी तक छिपा रहता है।',
    'Demonstrates moderation gating in the admin queue.',
    'एडमिन कतार में मॉडरेशन जांच दिखाने के लिए।',
    'pottery',
    320,
    10,
    'pending_review'
  ),
  (
    prod_stole_id,
    textile_shop_id,
    'Sample Craft — Kota Doria Handloom Stole',
    'सैंपल उत्पाद — कोटा डोरिया स्टोल',
    'Synthetic demo gossamer cotton-silk wrap woven on a pit loom.',
    'डेमो के लिए पिट लूम पर बुना हल्का कॉटन-सिल्क स्टोल।',
    'Showcases multi-shop checkout alongside pottery items.',
    'मिट्टी के उत्पादों के साथ मल्टी-शॉप चेकआउट दिखाता है।',
    'textiles',
    1250,
    6,
    'approved'
  )
  on conflict (id) do nothing;

  -- Clearly labeled synthetic social stories backed by safe bundled demo assets.
  insert into public.social_posts (
    id, shop_id, author_user_id, caption_en, caption_hi,
    product_ids, media_type, media_path, is_local_asset, is_published
  ) values
  (
    post_pottery_id,
    pottery_shop_id,
    pottery_seller_uid,
    'Sample Demo — Fresh morning kiln batch of Terracotta Diyas ready for gifting.',
    'सैंपल डेमो — सुबह की भट्टी से तैयार मिट्टी के दीयों का नया बैच।',
    array[prod_diya_id],
    'image',
    'diyas',
    true,
    true
  ),
  (
    post_textile_id,
    textile_shop_id,
    textile_seller_uid,
    'Sample Demo — Warp threads set for today''s Kota Doria handloom weave.',
    'सैंपल डेमो — आज की कोटा डोरिया बुनाई के लिए तैयार ताना-बाना।',
    array[prod_stole_id],
    'image',
    'textile',
    true,
    true
  )
  on conflict (id) do nothing;

  -- Buyer pre-follows one demo studio for "Following" filter demonstrations.
  insert into public.follows (user_id, shop_id)
  values (buyer_uid, pottery_shop_id)
  on conflict (user_id, shop_id) do nothing;

  -- One historical simulated sample order placed today so "Today's orders" works immediately.
  insert into public.orders (
    id, buyer_user_id, shop_id, seller_user_id, shop_name,
    status, payment_status, idempotency_key, request_items, placed_at
  ) values (
    sample_order_id,
    buyer_uid,
    pottery_shop_id,
    pottery_seller_uid,
    'Sample Studio — Meera Terracotta',
    'demo_placed',
    'simulated',
    sample_order_key,
    jsonb_build_array(jsonb_build_object('product_id', prod_diya_id, 'quantity', 1)),
    now()
  ) on conflict (id) do nothing;

  insert into public.order_items (
    id, order_id, product_id, shop_id, seller_user_id, shop_name,
    product_title_en, product_title_hi, unit_price_inr, quantity
  ) values (
    'd6000000-0000-0000-0000-000000000403',
    sample_order_id,
    prod_diya_id,
    pottery_shop_id,
    pottery_seller_uid,
    'Sample Studio — Meera Terracotta',
    'Sample Craft — Terracotta Diya Set',
    'सैंपल उत्पाद — मिट्टी के दीये सेट',
    450,
    1
  ) on conflict (id) do nothing;

  insert into public.khata_entries (
    id, shop_id, customer_name, amount_inr, direction, note
  ) values (
    sample_khata_id,
    pottery_shop_id,
    'Ramesh Sample Store',
    600,
    'they_owe',
    'Sample Demo — synthetic khata entry'
  ) on conflict (id) do nothing;
end;
$$;
