-- Image-first artisan studio stories and buyer shop follows.
create table public.social_posts (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.seller_profiles(id) on delete cascade,
  author_user_id uuid not null references public.profiles(id) on delete cascade,
  caption_en text not null check (length(btrim(caption_en)) between 1 and 500),
  caption_hi text not null check (length(btrim(caption_hi)) between 1 and 500),
  product_ids uuid[] not null default '{}',
  media_type text not null default 'image' check (media_type in ('image', 'video')),
  media_path text not null check (length(btrim(media_path)) between 1 and 500),
  is_local_asset boolean not null default false,
  save_count integer not null default 0 check (save_count >= 0),
  like_count integer not null default 0 check (like_count >= 0),
  is_published boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.social_posts enable row level security;
create index social_posts_by_shop on public.social_posts(shop_id, created_at desc);

create table public.follows (
  user_id uuid not null references public.profiles(id) on delete cascade,
  shop_id uuid not null references public.seller_profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, shop_id)
);
alter table public.follows enable row level security;
create index follows_by_shop on public.follows(shop_id);

revoke all on public.social_posts, public.follows from public, anon, authenticated;
grant select on public.social_posts to anon, authenticated;
grant insert (shop_id, author_user_id, caption_en, caption_hi, product_ids,
  media_type, media_path, is_local_asset, is_published)
  on public.social_posts to authenticated;
grant update (caption_en, caption_hi, product_ids, is_published)
  on public.social_posts to authenticated;
grant delete on public.social_posts to authenticated;
grant select, insert, delete on public.follows to authenticated;

create policy social_post_public_read on public.social_posts for select to anon, authenticated
  using (is_published = true and exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.approval_status = 'approved'
  ));

create policy social_post_owner_read on public.social_posts for select to authenticated
  using (exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())
  ));

create policy social_post_owner_insert on public.social_posts for insert to authenticated
  with check (
    author_user_id = (select auth.uid())
    and (
      is_local_asset = true
      or (
        split_part(media_path, '/', 1) = (select auth.uid())::text
        and split_part(media_path, '/', 2) <> ''
        and split_part(media_path, '/', 3) <> ''
      )
    )
    and exists (
      select 1 from public.seller_profiles s
      where s.id = shop_id
        and s.owner_user_id = (select auth.uid())
        and s.approval_status = 'approved'
    )
  );

create policy social_post_owner_edit on public.social_posts for update to authenticated
  using (exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())
  ));

create policy social_post_owner_delete on public.social_posts for delete to authenticated
  using (exists (
    select 1 from public.seller_profiles s
    where s.id = shop_id and s.owner_user_id = (select auth.uid())
  ));

create policy follows_owner_read on public.follows for select to authenticated
  using (user_id = (select auth.uid()));

create policy follows_owner_insert on public.follows for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.seller_profiles s
      where s.id = shop_id and s.approval_status = 'approved'
    )
  );

create policy follows_owner_delete on public.follows for delete to authenticated
  using (user_id = (select auth.uid()));

create policy social_object_public_read on storage.objects for select to anon, authenticated
  using (
    bucket_id = 'product-media'
    and exists (
      select 1 from public.social_posts sp
      join public.seller_profiles s on s.id = sp.shop_id
      where sp.is_published = true
        and sp.is_local_asset = false
        and s.approval_status = 'approved'
        and sp.media_path = name
    )
  );

create function public.shop_follower_counts(p_shop_ids uuid[])
returns table (shop_id uuid, follower_count integer)
language sql
stable
security definer
set search_path = ''
as $$
  select s.id as shop_id, count(f.user_id)::integer as follower_count
  from public.seller_profiles s
  left join public.follows f on f.shop_id = s.id
  where s.id = any(coalesce(p_shop_ids, '{}'))
    and s.approval_status = 'approved'
  group by s.id;
$$;
revoke all on function public.shop_follower_counts(uuid[]) from public, anon, authenticated;
grant execute on function public.shop_follower_counts(uuid[]) to anon, authenticated;
