# Phase 3 — Seller verification and business tools

Branch: `phase-3-seller-tools`. Precondition: Phases 1–2 done. Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/SECURITY.md`. Follow the slice loop until every exit criterion is ticked.

## Goal

Sellers are onboarded and verified (simulated, no real KYC), photograph products with quality guidance, an admin approves sellers and products independently, and sellers manage orders, inventory, earnings and a basic khata ledger. Voice and typed paths both work.

## Assumptions to flag in HANDOFF before starting

- Verification is simulated: a short voice-guided form (name, craft, city, optional ID-photo placeholder text) that moves the shop `pending → approved/rejected`. No Aadhaar/PAN stored.
- Admin UI is in-app, visible only when `profiles.is_admin` is true (not a third `Experience`).

## Slices

1. **Voice-guided onboarding.** Step-by-step flow (spoken prompts optional, text always) collecting shop details; submit sets `pending`; status screen shows pending/approved/rejected with reason (`SellerRepository.submitForVerification`).
2. **Photo capture/upload.** `image_picker` (or camera) + compression to <= 512 KB; compute `PhotoQualityReport` natively in Dart in an isolate (width, brightness, contrast, sharpness thresholds from `photo_quality.dart`); coaching messages in Hindi/English ("थोड़ी और रोशनी चाहिए"); upload to the private draft bucket; attach to product as `ProductMedia`. Permission denial falls back to gallery.
3. **Admin approval.** `UserRole.admin`, admin queue screens for sellers and products with approve/reject + reason, via RPCs `admin_review_seller` / `admin_review_product` that check `is_admin`. Seller approval and product approval remain independent checks; test that approving one never approves the other. Moderation actions logged (`moderation_events`).
4. **Orders for sellers.** Status transitions `confirmed → packed → shipped → delivered / cancelled` through an RPC enforcing allowed transitions and ownership; seller order list and detail; realtime or pull refresh.
5. **Inventory.** Stock edit (typed + voice "stock 10 कर दो"), decrement on order, restock on cancel, out-of-stock hidden from public feed.
6. **Earnings.** Today/7-day/30-day totals computed server-side from non-cancelled orders; labeled as simulated while payments are simulated.
7. **Khata.** Table `khata_entries` (shop, customer_name, amount_inr, direction: they_owe / paid, note, created_at) with RLS to the shop owner; list, add, mark paid; voice intents `recordReceivable` / `recordPayment` with confirmation and the amount guardrail.
8. **Tests and docs.** RLS tests for new tables/RPCs, widget tests for onboarding and admin, update `DATA_MODELS.md`, `API_CONTRACTS.md`, `SECURITY.md`, `CURRENT_STATUS.md`.

## Exit criteria

- [ ] Gate green; new RLS tests pass.
- [ ] A new seller can onboard, get approved by an admin, upload a photographed product, get that product approved, and see it live; each approval independently required.
- [ ] Sellers can progress an order through the allowed statuses; invalid transitions rejected server-side.
- [ ] Khata and earnings correct against fixtures; all simulated money labeled.
- [ ] `prompts/review-phase.md` run and findings fixed; HANDOFF updated.

Self-loop rules as in `CLAUDE.md`.
