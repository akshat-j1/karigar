# Phase 4 — Pinterest-style buyer marketplace

Branch: `phase-4-buyer-marketplace`. Precondition: Phase 1 done and Phase 3 approval pipeline available (approved products exist). Read `CLAUDE.md` and `docs/HANDOFF.md`. Follow the slice loop until every exit criterion is ticked.

## Goal

A polished buyer experience over real shared data: masonry feed, rich product pages, artisan profiles with stories and short videos, search/categories/saves/follows, and a cart with simulated checkout that creates real seller-visible orders.

## Slices

1. **Feed.** Masonry grid over `listPublicCatalog` with paging, pull-to-refresh, skeleton loading, empty and error states, cached images (`cacheWidth`, placeholders). Aspect ratio from `ProductMedia`.
2. **Product page.** Media carousel, price, stock state, shop link, story text (en/hi), save, add to cart, buy now. Clear "demo checkout" labeling.
3. **Artisan profile.** Shop header, craft story, products grid, follow button, posts. Route from product and feed tiles.
4. **Social posts.** `social_posts` table + RLS (author = shop owner; public read only for approved shops); image posts first; short videos (<= 30 s, size-capped, `video_player`, no autoplay with sound) as the last item of this slice and the first thing to cut.
5. **Search and categories.** Server-side search (`ilike`/trigram) over name, shop, craft in en/hi; extend categories beyond pottery/textiles/decor with ARB labels; voice search keeps working through `normalizeBuyerQuery`.
6. **Saves and follows.** `saved_items` and `follows` with RLS; saved screen; counts.
7. **Cart and simulated checkout.** Multi-item cart UI over `CartRepository`; `place_cart_order` RPC (atomic, per-seller split, stock check, idempotent); order confirmation screen labeled simulated; buyer order history; orders appear in the right seller's Studio (verify by shop id, not name).
8. **Tests and docs.** Widget tests for feed/cart/checkout with fakes, RLS tests for new tables, update docs.

## Exit criteria

- [ ] Gate green offline.
- [ ] Only approved seller + approved product + in-stock items are listed or purchasable, verified at the database level.
- [ ] Two-device check: buyer order shows up in the seller's Studio.
- [ ] Empty, loading, offline and error states exist for feed, product, cart, orders.
- [ ] `prompts/review-phase.md` run and findings fixed; HANDOFF updated.

Self-loop rules as in `CLAUDE.md`.
