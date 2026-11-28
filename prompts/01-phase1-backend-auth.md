# Phase 1 — Authentication and shared backend (highest priority)

Branch: `phase-1-backend-auth`. Read `CLAUDE.md` and `docs/HANDOFF.md` first. Follow the slice loop in `CLAUDE.md` until every exit criterion below is ticked.

## Goal

Replace local demo data with real shared data on Supabase (auth, database, storage, RLS) while keeping demo mode working with no keys. Deliver spine S1.

## Needs from the human (ask once at the start, then continue with what is not blocked)

Supabase URL + anon key in `.env.dev.json`, project linked via CLI (`docs/SETUP.md` §4). Until then, build and test everything against fakes and write SQL you can apply later.

## Slices (each ends with the gate green and a commit)

1. **AppConfig and mode switch.** `lib/src/core/config/app_config.dart` reads `SUPABASE_URL`/`SUPABASE_ANON_KEY` from `String.fromEnvironment`. Enable Supabase mode only when both values are configured. Missing values and the `.env.example` placeholders select demo mode. Display a "Demo data" label in demo mode and test these cases.
2. **Schema migrations** in `supabase/migrations/` (numbered, RLS enabled in the same file): `profiles` (id = auth user, display_name, preferred_language, is_admin default false), `seller_profiles` (owner, shop fields, `approval_status`), `products` (shop_id, INR integer price, stock_count, `moderation_status`, en/hi text), `product_media`, `saved_items`, `orders`, `order_items` (store shop_id, seller_user_id, unit price snapshot). Signup trigger creates the profile.
3. **RLS and gates.** Public read of products only where seller `approved` AND product `approved` AND stock > 0. Sellers manage only their own rows and cannot set `moderation_status`/`approval_status` themselves (column-level guard or trigger). Buyers read their own orders; sellers read orders for their shop. Admin changes go through `SECURITY DEFINER` RPCs that check `is_admin`.
4. **`place_order` RPC.** Atomic, idempotency key, `FOR UPDATE` stock lock, server-side price, rejects products not offered for sale. Returns the order.
5. **RLS test script** `supabase/tests/rls.sql` (or documented two-user checklist) proving: unapproved product invisible to buyers, seller cannot self-approve, buyer cannot read others' orders, overselling impossible.
6. **Storage.** Buckets for product media with path convention `{auth.uid()}/{product_id}/...`; policies matching RLS; a Dart upload helper (no UI yet).
7. **Supabase repositories** in `lib/src/features/backend/supabase/` implementing `AuthRepository`, `SellerRepository`, `CatalogRepository`, `OrderRepository`, `CartRepository`. Preserve the sync-snapshot + async shape; refresh and notify. Map JSON in pure functions with unit tests (no network).
8. **Remove hard-wiring.** `MarketStore.sellerName` and shop-name matching become the signed-in seller's `shopId`. Reuse `Order.shopId` and add `sellerUserId` with backward-compatible JSON. Render past orders from order item snapshots so archived or sold-out products remain visible in Seller Studio. Move `catalog` seed access behind the local repository only. Update tests.
9. **Auth UI.** Email + password sign up / sign in / sign out, session restore on restart, role-aware home, "Continue in demo mode" kept. Language and mode persistence must still work. Widget tests with fake `AuthRepository`.
10. **Minimal typed seller path** (needed for S1): create shop (pending), create product (pending review) by typed form; seller sees own products with status. Buyer feed shows only approved ones.
11. **Spine S1 check.** Run the S1 journey from `docs/ROADMAP.md` against the real project with two accounts if credentials exist; otherwise run it against fakes and mark "real-backend S1: pending credentials" in HANDOFF. Record steps and results.
12. **Docs.** Update `API_CONTRACTS.md`, `DATA_MODELS.md`, `SECURITY.md`, `SETUP.md`, `CURRENT_STATUS.md`, `DECISIONS.md`.

## Exit criteria

- [ ] Gate green with no keys and no network.
- [ ] Demo mode unchanged in behavior and clearly labeled.
- [ ] All tables have RLS; RLS test script passes.
- [ ] No shop name or demo constant drives seller screens in Supabase mode.
- [ ] Client config contains only the project URL and public client key. Review secret-pattern matches in `git diff main...HEAD` and confirm every hit is a placeholder, variable name, or documentation reference.
- [ ] S1 passed (or explicitly pending credentials, with everything else done).
- [ ] `prompts/review-phase.md` run and findings fixed; HANDOFF updated.

## Self-loop reminder

After each slice: gate → docs → commit → tick in HANDOFF → next slice. Three failed attempts on one check: write the blocker, move on. If all remaining slices are blocked, stop and list exactly what you need.
