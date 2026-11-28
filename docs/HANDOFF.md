# Handoff log

Single source of truth for "where are we". Read first, update last. Keep it short and true.

## Snapshot

- **Date:** 2026-11-28
- **Current phase:** Phase 3 on `phase-3-seller-tools`
- **Current slice:** Phase 3.8 offline verification and review complete. Hosted S1, physical S2, and the hosted seller photo walkthrough are pending.
- **Baseline commit:** `20c9f90` verified in Git history. Onboarding kit committed as `973e63c`.
- **Gate (format + analyze + test):** Passed 2026-11-28 on Windows with 81 formatted files, zero changes, zero analyzer issues, and 34 tests. Eight offline Deno tests, five Edge Function type checks, and four PostgreSQL assertion suites passed.
- **Android:** Baseline debug APK passed in Phase 1. ADB reported no connected device during Phase 3. Physical camera, audio capture, playback, and Hindi S2 remain pending.
- **Backend:** Seventeen numbered migrations and five voice Edge Functions are in the local branch. Demo mode uses local repositories with no keys.
- **Supabase project linked:** no · **Migrations and functions deployed:** no · **Project secrets:** pending · **`.env.dev.json`:** ignored placeholders.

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

- [ ] Link the dev Supabase project and apply the committed migrations once credentials are available. Use separate seller, admin, and buyer sessions for the hosted seller verification and publication walkthrough. [Phase 3 setup](SETUP.md#phase-3-seller-and-admin-walkthrough)
- [ ] Connect a physical Android device for product camera capture, gallery fallback, and the hosted photo upload and review.
- [ ] Set Sarvam and Groq credentials and generate the action-signing value in the dev project's Edge Function secrets. [Setup §5](SETUP.md#5-ai-and-voice-keys-phase-2-server-side-only)
- [ ] Connect a physical Android device for the live Hindi S2 correction and order query.
- [ ] Put the dev Supabase project URL and public anon or publishable key in the ignored `.env.dev.json`, then sign in to the CLI and link the dev project. Hosted migration application and real S1 wait on this setup. [Setup §4](SETUP.md#4-supabase-phase-1)
- [ ] Use separate seller and buyer sessions for hosted S1, with an admin account or SQL Editor access for the two approvals. [S1 steps](SETUP.md#verify-the-database-locally)

### Later phases and device checks

- [ ] Connect an Android phone via USB, accept its debugging prompt, and install the Hindi and English offline speech packs.
- [ ] Wispr partner access remains unconfirmed. Sarvam is the configured STT path.
- [ ] Confirm the demo deadline, time zone and judging format. The earlier 21 Nov 2026 date has passed. **Current deadline:** awaiting confirmation.

## Next step

Provision the dev backend and voice secrets per Setup §§4–5. Run hosted S1, physical S2, and the Phase 3 seller, admin, and buyer walkthrough. Record camera, audio, review, and Storage results here.

## Phase checklist

- [x] 0 Baseline verified on Windows (format, analysis, tests and APK)
- [ ] 1 Authentication and shared backend · spine S1
- [ ] 2 Voice-first Seller Studio · spine S2
- [ ] 3 Seller verification and business tools
- [ ] 4 Pinterest-style buyer marketplace
- [ ] 5 Multilingual expansion and polish
- [ ] 6 Integration, testing, hackathon demo · spine S3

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
