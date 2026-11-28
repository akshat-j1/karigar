create view public.public_social_posts
with (security_invoker = true) as
select sp.*
from public.social_posts sp
join public.seller_profiles s on s.id = sp.shop_id
where sp.is_published = true
  and s.approval_status = 'approved';

grant select on public.public_social_posts to anon, authenticated;
