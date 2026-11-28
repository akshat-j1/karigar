-- Safe cleanup for karigar-dev demo fixtures ONLY.
-- Deletes rows owned strictly by '@demo.karigar.example.com' accounts and their deterministic shops/products.
-- Never touches real developer accounts, real shops, or non-demo test fixtures.

with demo_users as (
  select id from auth.users where email like '%@demo.karigar.example.com'
),
demo_shops as (
  select id from public.seller_profiles where owner_user_id in (select id from demo_users)
),
demo_products as (
  select id from public.products where shop_id in (select id from demo_shops)
),
del_mod as (
  delete from public.moderation_events
  where admin_user_id in (select id from demo_users)
    or target_id in (select id from demo_shops)
    or target_id in (select id from demo_products)
),
del_pending as (
  delete from public.pending_actions where user_id in (select id from demo_users)
),
del_limits as (
  delete from public.voice_rate_limits where user_id in (select id from demo_users)
),
del_cart as (
  delete from public.cart_items
  where user_id in (select id from demo_users)
    or product_id in (select id from demo_products)
),
del_saved as (
  delete from public.saved_items
  where user_id in (select id from demo_users)
    or product_id in (select id from demo_products)
),
del_follows as (
  delete from public.follows
  where user_id in (select id from demo_users)
    or shop_id in (select id from demo_shops)
),
del_posts as (
  delete from public.social_posts
  where author_user_id in (select id from demo_users)
    or shop_id in (select id from demo_shops)
),
del_khata as (
  delete from public.khata_entries
  where shop_id in (select id from demo_shops)
),
del_order_items as (
  delete from public.order_items
  where order_id in (
    select id from public.orders
    where buyer_user_id in (select id from demo_users)
      or seller_user_id in (select id from demo_users)
      or shop_id in (select id from demo_shops)
  )
),
del_orders as (
  delete from public.orders
  where buyer_user_id in (select id from demo_users)
    or seller_user_id in (select id from demo_users)
    or shop_id in (select id from demo_shops)
),
del_media as (
  delete from public.product_media
  where product_id in (select id from demo_products)
),
del_products as (
  delete from public.products
  where shop_id in (select id from demo_shops)
),
del_shops as (
  delete from public.seller_profiles
  where owner_user_id in (select id from demo_users)
),
del_profiles as (
  delete from public.profiles
  where id in (select id from demo_users)
)
delete from auth.users
where id in (select id from demo_users);
