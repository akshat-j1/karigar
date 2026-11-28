create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  preferred_language text not null default 'en' check (preferred_language in ('en', 'hi')),
  is_admin boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

create table public.seller_profiles (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null unique references public.profiles(id),
  shop_name text not null check (length(btrim(shop_name)) between 1 and 120),
  artisan_name text not null check (length(btrim(artisan_name)) between 1 and 120),
  description_en text,
  description_hi text,
  city text,
  state text,
  categories text[] not null default '{}' check (categories <@ array['pottery', 'textiles', 'decor']),
  approval_status text not null default 'pending'
    check (approval_status in ('pending', 'approved', 'rejected', 'suspended')),
  review_outcome_reason text,
  created_at timestamptz not null default now()
);
alter table public.seller_profiles enable row level security;

create table public.products (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.seller_profiles(id),
  title_en text not null check (length(btrim(title_en)) between 1 and 160),
  title_hi text not null check (length(btrim(title_hi)) between 1 and 160),
  description_en text,
  description_hi text,
  story_en text,
  story_hi text,
  category text not null check (category in ('pottery', 'textiles', 'decor')),
  price_inr integer not null check (price_inr > 0),
  stock_count integer not null check (stock_count >= 0),
  moderation_status text not null default 'pending_review'
    check (moderation_status in ('draft', 'pending_review', 'approved', 'rejected', 'removed')),
  review_outcome_reason text,
  created_at timestamptz not null default now()
);
alter table public.products enable row level security;
create index products_by_shop on public.products(shop_id);

create table public.product_media (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id),
  object_path text not null unique,
  aspect_ratio double precision not null default 1 check (aspect_ratio > 0 and aspect_ratio < 100),
  sort_order integer not null default 0,
  alt_text_en text,
  alt_text_hi text
);
alter table public.product_media enable row level security;
create index product_media_by_product on public.product_media(product_id);

create table public.saved_items (
  user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id),
  primary key (user_id, product_id)
);
alter table public.saved_items enable row level security;

create table public.cart_items (
  user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id),
  quantity integer not null check (quantity > 0),
  primary key (user_id, product_id)
);
alter table public.cart_items enable row level security;

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  buyer_user_id uuid not null references public.profiles(id),
  shop_id uuid not null references public.seller_profiles(id),
  seller_user_id uuid not null references public.profiles(id),
  shop_name text not null,
  idempotency_key uuid not null,
  request_items jsonb not null,
  status text not null default 'demo_placed' check (status = 'demo_placed'),
  payment_status text not null default 'simulated' check (payment_status = 'simulated'),
  placed_at timestamptz not null default now(),
  unique (buyer_user_id, idempotency_key)
);
alter table public.orders enable row level security;
create index orders_by_shop on public.orders(shop_id, placed_at);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id),
  product_id uuid not null,
  shop_id uuid not null references public.seller_profiles(id),
  seller_user_id uuid not null references public.profiles(id),
  shop_name text not null,
  product_title_en text not null,
  product_title_hi text not null,
  unit_price_inr integer not null check (unit_price_inr > 0),
  quantity integer not null check (quantity > 0)
);
alter table public.order_items enable row level security;
create index order_items_by_order on public.order_items(order_id);

-- The auth service inserts the user before a JWT for that user exists.
-- Only the trigger can invoke this function.
create function public.create_signup_profile() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is not null and auth.uid() <> new.id then
    raise exception 'Signup identity mismatch' using errcode = '42501';
  end if;
  insert into public.profiles (id, display_name)
  values (new.id, left(coalesce(new.raw_user_meta_data->>'display_name', ''), 120));
  return new;
end;
$$;
revoke all on function public.create_signup_profile() from public, anon, authenticated;
create trigger create_signup_profile after insert on auth.users
  for each row execute function public.create_signup_profile();

insert into public.profiles (id, display_name)
select id, left(coalesce(raw_user_meta_data->>'display_name', ''), 120)
from auth.users on conflict (id) do nothing;
