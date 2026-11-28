# Handoff log

Single source of truth for "where are we". Read first, update last. Keep it short and true.

## Snapshot

- **Date:** 2026-11-28
- **Current phase:** Phase 6 Final Integration, Security Hardening & Demo Prep (`phase-6-final-integration` — M1–M4 complete; M5 checklist prepared pending physical Android hardware)
- **Current slice:** Phase 6 M1 (S3 E2E + error/fallback matrix), M2 (full security & artifact audit + checkout/non-TTS hardening), M3 (idempotent `karigar-dev` seed/reset scripts + `DEMO_GUIDE.md`), M4 (`android/app/build.gradle.kts` external release signing guard + dev/prod docs), and M5 checklist (`DEVICE_TEST_LOG.md`) verified cleanly offline and via consolidated Chrome E2E on `karigar-dev` (`qbascxzkjnnkxfmksliz`, Mumbai `ap-south-1`).
- **Baseline commit:** `5301488` (`main` after Phase 5 PR #3 merge).
- **Gate (format + analyze + test + deno + sql):** Passed 2026-11-28 with `102` formatted Dart files (`0` changes), `0` analyzer issues, `79` Flutter unit/widget/a11y/perf/S3 tests passing, `8/8` Deno Edge Function tests & typechecks passing, and all `5` PostgreSQL RLS/security suites (`rls.sql`, `storage_rls.sql`, `seller_tools.sql`, `voice_actions.sql`, `social_rls.sql`) passing against `karigar-dev`.
- **Web, Android & Chrome E2E:** `flutter build web --dart-define-from-file=.env.dev.json` (`build/web`) and `flutter build apk --debug --dart-define-from-file=.env.dev.json` (`app-debug.apk`) succeeded, and `gradlew assembleRelease` fails explicitly without gitignored `android/key.properties`. Consolidated Chrome E2E on `http://127.0.0.1:4173` passed Demo Mode fallback, Hindi Seller S3 voice clarify/confirm & pending isolation, independent Admin approvals, multi-shop Buyer Cart & Demo checkout (`2` separate orders, `₹1,800`), Seller `"आज कितने ऑर्डर आए?"`, and Marathi disabled-mic typed fallback. All physical phone hardware checks remain **Pending** in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md).
- **Backend:** 20 numbered migrations (through `20261128002000_profile_language_marathi.sql`) and five voice Edge Functions deployed on `karigar-dev`. Demo mode uses local repositories with no keys; repeatable dev fixtures live in [scripts/demo_karigar_dev.sh](../scripts/demo_karigar_dev.sh).
- **Supabase project linked:** yes (`karigar-dev` / `qbascxzkjnnkxfmksliz`) · **Migrations and functions deployed:** yes · **Project secrets:** `ACTION_HMAC_SECRET`, `SARVAM_API_KEY`, `GROQ_API_KEY` set on `karigar-dev` · **`.env.dev.json`:** gitignored dev config.

## What works now

Shared Seller Studio has simulated verification, private draft product photos with bilingual guidance, independent seller and product review, order fulfillment and cancellation, stock editing, simulated earnings, and khata. Stock changes and ledger actions can use signed voice confirmations. Demo orders update seed availability, and Seller Studio can still read sold-out seed products.

## Phase 3 assumptions

1. Verification is simulated. A guided form collects name, craft, and city, with an optional sample ID-photo placeholder. No Aadhaar, PAN, or real identity images are collected.
2. Sellers submit for pending review. An in-app admin with `profiles.is_admin` can approve or reject sellers and products independently. Admin is a capability within the existing modes.

The offline suite covers email auth with fakes, the typed S1 journey, the demo checkout and voice fallback, and language/mode persistence. Seller Studio reads order item snapshots even after products sell out. Native PostgreSQL passed the marketplace and media SQL assertions with minimal Auth and Storage schema fixtures. Two simultaneous database connections verified the last-unit stock lock and idempotent retries.

## S2 verification · 2026-11-28

1. Mocked voice turns opened an editable product confirmation. The Hindi correction “नहीं, बीस नहीं, पच्चीस रुपये” replaced the ₹20 proposal with ₹25. The widget submitted only the revised action, then answered the Hindi order query.
2. Deno fixtures covered Hindi and Hinglish numbers, English amounts, and comma grouping. A mocked Groq value of ₹50 for “twenty five rupees” now requires clarification. Invalid decimal and negated edits could retain an earlier amount before review. The interpreter now clears that field and asks again. Full transcript edits derive the slots again.
3. PostgreSQL assertions verified pending shop and product creation, rejection of tampered signatures, cross-user denial, replay protection, and rate limits. A Flutter test verified that a two-line checkout counts as one order.
4. Network-failure fixtures used deterministic replies with Simple mode, and microphone failure kept typed input available. The typed product form can also save a short description.

**Physical-device S2 is pending keys and device.** Hosted Auth, Sarvam transcription and playback, Groq extraction, and the full Android correction journey still need live verification.

## Phase 2 independent review

`prompts/review-phase.md` ran in a fresh review context. Findings covered amount grouping and negation, ambiguous edits, counting order lines as orders, language capability claims, partial device transcripts, automatic turn caps, and switching back to Sarvam after a device fallback. Those findings were fixed. The reviewer independently passed the seven Deno tests, five entrypoint type checks, and all SQL suites. The final branch passed the Flutter gate after the fixes. The branch diff contains variable names, documentation, and test fixtures for credentials.

## S1 verification · 2026-11-28

1. Seller A signed up through the widget test and created “River Studio” and a one-unit listing with the typed forms. Both entered pending review and the listing appeared in Seller Studio.
2. Buyer B signed into a separate session against the shared fake backend. The feed was empty before review and stayed empty after only the shop was approved. The listing appeared after product approval and refresh.
3. Buyer B placed a simulated-payment order. The listing sold out and left the buyer feed. After restoring the buyer session, Profile still showed its receipt. Seller A refreshed Orders and saw the title and ₹250 price from the stored line.
4. The no-key demo journey, email confirmation prompt, session restore, sign-out, and language/mode restore passed.

**real-backend S1: pending credentials.** Live Auth, PostgREST and the Storage API still need verification against a Supabase project.

## Independent phase review · 2026-11-28

`prompts/review-phase.md` ran in a fresh review context. The reviewer independently passed the slice 10 gate and both SQL scripts. They flagged false success from overlapping checkout calls, missing receipt recovery for sold-out listings, and trailing whitespace in the data model doc. The checkout guard now rejects a second pending call and Buyer Profile loads authorized receipts after restart. PostgreSQL confirmed that a same-statement read misses newly inserted order items, so the SDK now reads committed lines separately. A mocked SDK test covers failed receipt reads and idempotent retry completion. The final gate passed after the fixes.

## Needs human

- [x] Apply migration `20261128002000_profile_language_marathi.sql` on `karigar-dev` and verify EN/HI/MR persistence, Marathi voice gating, accessibility, and Chrome E2E.
- [ ] Connect two physical Android devices for camera capture, gallery fallback, live microphone Hindi S2 correction, spoken playback, mid-range profiling, and TalkBack checks in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md).
- [ ] Review Marathi Beta translations (`app_mr.arb`) with a native Marathi speaker and confirm hackathon demo deadline/time zone/judging format (`S3`).
- [ ] Wispr partner access remains unconfirmed; Sarvam STT (`saaras:v4`) is the active server-side speech path.

## Next step

Execute the 10-item physical Android device checklist in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md) on real Android handsets, review the open Phase 6 draft PR on `phase-6-final-integration`, and (when ready for production shipping) provision a separate production Supabase project + upload keystore (`android/key.properties`) per [SETUP.md §7](SETUP.md#7-release-signing--environments-phase-6).

## Phase checklist

- [x] 0 Baseline verified on Windows (format, analysis, tests and APK)
- [x] 1 Authentication and shared backend · spine S1 (hosted dev verified)
- [x] 2 Voice-first Seller Studio · spine S2 (hosted Sarvam/Groq dev verified; physical device audio pending)
- [x] 3 Seller verification and business tools (hosted dev verified; physical camera pending)
- [x] 4 Pinterest-style buyer marketplace (Milestones 1–6 verified offline & Chrome E2E on `karigar-dev`; short videos deferred per cut line)
- [x] 5 Multilingual expansion and polish (Milestones 1–6 offline, SQL, and Chrome E2E verified; physical-device hardware matrix tracked in `DEVICE_TEST_LOG.md`)
- [x] 6 Integration, testing, hackathon demo · spine S3 (Milestones 1–4 complete; physical-device M5 checklist prepared pending Android hardware in `DEVICE_TEST_LOG.md`)

Slice-level checklists live in each phase prompt and in `docs/ROADMAP.md`. Tick them here as they complete.

- [x] Phase 1.1 compile-time config classification and demo labels. Gate 2026-11-28 passed with 48 files formatted, zero analyzer issues, and 19 tests.
- [x] Phase 1.2 schema and signup profile trigger. Migration applied in disposable embedded PostgreSQL with Auth fixtures. Hosted application is pending.
- [x] Phase 1.3 separate public gates, owner policies, and guarded admin RPCs. Windows offline gate passed.
- [x] Phase 1.4 atomic server-priced checkout. Native PostgreSQL verified the last-unit race and concurrent retry. Windows offline gate passed.
- [x] Phase 1.5 RLS SQL assertions passed on disposable PostgreSQL with Auth fixtures. Windows offline gate passed.
- [x] Phase 1.6 private media bucket and upload helper. Storage SQL policy assertions and Windows offline gate passed.
- [x] Phase 1.7 Supabase adapters and pure mapping tests. Windows offline gate passed.
- [x] Phase 1.8 Shop IDs scope Seller Studio and order history uses item snapshots. Legacy records and demo behavior passed the Windows offline gate.
- [x] Phase 1.9 Email sign-in, signup confirmation, sign-out, session restore and demo entry. Fake Auth widget verification passed the Windows offline gate.
- [x] Phase 1.10 Typed forms create pending shops and listings. Seller review status and the buyer feed passed the Windows offline gate.
- [x] Phase 1.11 S1 passed with two fake sessions. Real-backend S1 stays pending credentials.
- [x] Phase 1.12 Setup, API contracts, data models, security, status, and decisions match the implementation.

### Phase 1 exit checks

- [x] Offline format, analysis, and tests passed with no client keys.
- [x] No-key demo checkout and preferences passed with visible demo labeling.
- [x] All marketplace tables enable RLS. Marketplace and storage SQL assertions passed against PostgreSQL fixtures.
- [x] Shared Seller Studio uses shop IDs and order snapshots.
- [x] Client configuration contains the project URL and public client key only. Secret-pattern matches in the branch diff are placeholders, configuration names, test fixtures, or documentation references.
- [x] S1 passed with fakes. Real-backend S1 is explicitly pending credentials.
- [x] Independent phase review ran, findings were fixed, and this handoff was updated.

## Phase 2 slices

- [x] Phase 2.1 Voice request guard, JWT verification, CORS, time and size caps, and per-user rate limits.

- [x] Phase 2.2 Sarvam request and provider error tests passed with mocked fetch.

- [x] Phase 2.3 PCM recording, microphone permission, and capability-based device fallback adapter.

- [x] Phase 2.4 Strict Groq schema, deterministic fallback, and staged clarification context.

- [x] Phase 2.5 Server-confirmed voice actions, numeric reconciliation, supersession, and SQL replay checks.

- [x] Phase 2.6 Remote assistant adapter maps clarification, confirmation, and simple mode.

- [x] Phase 2.7 Editable transcript and fields, Hindi corrections, confirmed pending writes, and typed fallback.

- [x] Phase 2.8 Orders, saved items, products, and simulated earnings text responses.

- [x] Phase 2.9 Provider-checked Sarvam playback and opt-in hands-free controls. Live audio verification pending.

- [x] Phase 2.10 S2 passed with fake voice turns and local SQL. Physical-device S2 is pending keys and a connected phone.
- [x] Phase 2.11 Voice architecture, endpoints, capability matrix, setup, and security docs are current.

### Phase 2 exit checks

- [x] Flutter and Edge Function checks passed offline with vendor calls mocked.
- [x] No vendor credentials in the app, assets, application logs, or commits.
- [x] Voice writes require server confirmation, ownership, single use, and numeric bounds.
- [x] Typed input and forms remain available when speech or network is unavailable.
- [x] S2 passed offline. The physical-device run is explicitly pending keys and device.
- [x] Independent phase review findings were fixed and recorded.

## Phase 3 slices

- [x] Phase 3.1 Guided simulated onboarding, pending submission, and seller review status.

- [x] Phase 3.2 Camera and gallery paths, isolate photo coaching, and a 512 KiB draft upload cap.

- [x] Phase 3.3 Admin profile capability, separate queues, draft previews, and moderation audit events.

- [x] Phase 3.4 Seller order detail, pull refresh, fulfillment transitions, and one-time cancellation restock.

- [x] Phase 3.5 Typed stock edits and public sold-out filtering. Stock voice execution is covered with the shared business actions in slice 7.

- [x] Phase 3.6 Server totals for today, seven days, and thirty days in India time.

- [x] Phase 3.7 Owner-only khata, payment settlement, and signed stock and ledger voice confirmations.

- [x] Phase 3.8 Onboarding and admin widget tests, photo and sign-out regressions, order and khata SQL assertions, and updated setup and backend contracts.

### Phase 3 exit checks

- [x] Offline gate and RLS assertions passed.
- [x] The offline onboarding, prepared photo attachment, and independent approval journey passed. SQL checked both approval orders.
- [ ] Live camera upload and buyer publication still require the linked project and a physical Android device.
- [x] SQL proved valid fulfillment, rejection of skipped or terminal transitions, and one-time stock restoration.
- [x] Khata privacy, settlement, and earnings windows passed fixtures. Payments, earnings, and ledger samples are labeled in the app.
- [x] Independent phase review ran, findings were fixed, and this handoff was updated.

### Phase 3 independent review

The fresh review followed `prompts/review-phase.md`. It found stale moderation decisions, editable submitted verification, legacy approval RPCs, stock writes that could prevent cancellation, demo inventory gaps, unbound voice payment targets, and ledger data surviving an account switch. Seller details now submit atomically. Moderation checks the reviewed snapshot and attached files. The order transaction restores inventory within the stock budget, demo availability follows persisted orders, voice settlement targets a specific entry, and sign-out closes private routes. The branch credential scan found only configuration names, placeholders, documentation, and fake fixture values.

## Session log (append only, newest last)

- 2026-11-28 — Repo audited, CLAUDE.md, SETUP.md, ROADMAP.md, HANDOFF.md, DECISIONS.md and `prompts/` added. No app code changed.
- 2026-11-28 — Verified the Windows gate and debug APK, fixed Android SDK setup, and updated setup, security, baseline, and Phase 1 docs. Physical device checks and hosted Supabase setup are pending.
- 2026-11-28 — Implemented Phase 1, passed the two-session fake S1 and local PostgreSQL policy and concurrency checks, and left hosted migrations pending.
- 2026-11-28 — Resolved checkout review findings and passed the final offline gate with 25 tests. The project link, hosted migration application, and live S1 are pending.
- 2026-11-28 — Completed Phase 2 offline, fixed independent review findings, and verified 30 Flutter tests, seven Deno tests, and three SQL assertion suites. Hosted S1 and device S2 remain pending.

- 2026-11-28 — Completed Phase 3 offline and addressed its independent review. The hosted workflow and physical camera remain pending.
- 2026-11-28 — Completed Phase 4 Buyer Marketplace across Milestones 1–6 on `phase-4-buyer-marketplace` (`karigar-dev`): cart persistence & shop-split checkout (`LocalCartRepository`, `SupabaseCartRepository`, `CartPage`), moderation isolation fix + regression test, multi-image `ProductDetailPage` carousel & craft stories, `ArtisanShopPage` storefront & discovery polish, image-first `social_posts` & `follows` (`SocialRepository`, `20261128001800` + `20261128001900` migrations, `social_rls.sql`), independent `review-phase` fixes (immediate demo story hydration, shared `orderStatusLabel`, stale shop/cart guards, `public_social_posts` view, Supabase contract tests), all 60 Flutter tests + 5 SQL/RLS suites + Web & APK builds + consolidated Chrome verification passing with 0 console errors and synthetic test records cleaned up.
- 2026-11-28 — Completed Phase 5 Multilingual Support, UI Polish & Performance across Milestones 1–6 on `phase-5-multilingual-polish`: string/semantics audit & ARB parity guard (`localized_labels.dart`, `localization_parity_test.dart`), explicit `languageCode` preference migration & `profiles.preferred_language` (`'en'`, `'hi'`, `'mr'`) migration `20261128002000`, Marathi Beta ARB (`app_mr.arb`) & `LanguageCapabilities` gating, reduced-motion transitions (`motionDuration`, `adaptiveMarketRoute`) + 48dp touch targets + `1.3x`–`2.0x` scaling (`motion_and_accessibility_test.dart`), bounded image decoding & scoped home rebuilds (`performance_benchmark_test.dart`), independent `review-phase` fixes (Seller Studio runtime STT/TTS guards, Seller Onboarding mic hiding in Marathi, 1.25x compact threshold, high-contrast `rust` followed badge, typed `CartPage` error localization), all 73 Flutter tests + 5 remote SQL/RLS suites + Web & APK builds + consolidated Chrome E2E verification passing; pending physical Android hardware matrix logged in `docs/DEVICE_TEST_LOG.md`.
