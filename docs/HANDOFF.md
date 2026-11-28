# Handoff log

Single source of truth for "where are we". Read first, update last. Keep it short and true.

## Snapshot

- **Date:** 2026-11-28
- **Current phase:** Phase 2 on `phase-2-voice-seller-studio`
- **Current slice:** Shared voice request guard. Phase 1 offline exit checks passed and hosted S1 remains pending.
- **Baseline commit:** `20c9f90` verified in Git history. Onboarding kit committed as `973e63c`.
- **Gate (format + analyze + test):** Passed 2026-11-28 on Windows without keys or network. Offline pub get succeeded, formatting checked 61 files with zero changes, analyzer found zero issues, and all 25 tests passed.
- **Android:** Doctor passes, all licenses are accepted, and the debug APK built. ADB listed no physical device. The demo walkthrough and speech packs still need verification on a phone.
- **Backend:** Supabase adapters, five numbered migrations, and RLS scripts are available locally. Demo mode uses local repositories with no keys.
- **Supabase project linked:** no · **Migrations pushed:** no · **Edge Function secrets set:** none · **`.env.dev.json`:** ignored placeholders.

## What works now

The offline suite covers email auth with fakes, the typed S1 journey, the demo checkout and voice fallback, and language/mode persistence. Seller Studio reads order item snapshots even after products sell out. Native PostgreSQL passed the marketplace and media SQL assertions with minimal Auth and Storage schema fixtures. Two simultaneous database connections verified the last-unit stock lock and idempotent retries.

## In progress

1. Validate bearer sessions with Supabase Auth before processing any audio or text.
2. Enforce persistent per-user limits and bounded request reads without logging speech.
3. Build and test vendor adapters and the S2 flow offline. Hosted and physical-device checks need access.

## S1 verification · 2026-11-28

1. Seller A signed up through the widget test and created “River Studio” and a one-unit listing with the typed forms. Both entered pending review and the listing appeared in Seller Studio.
2. Buyer B signed into a separate session against the shared fake backend. The feed was empty before review and stayed empty after only the shop was approved. The listing appeared after product approval and refresh.
3. Buyer B placed a simulated-payment order. The listing sold out and left the buyer feed. After restoring the buyer session, Profile still showed its receipt. Seller A refreshed Orders and saw the title and ₹250 price from the stored line.
4. The no-key demo journey, email confirmation prompt, session restore, sign-out, and language/mode restore passed.

**real-backend S1: pending credentials.** Live Auth, PostgREST and the Storage API still need verification against a Supabase project.

## Independent phase review · 2026-11-28

`prompts/review-phase.md` ran in a fresh review context. The reviewer independently passed the slice 10 gate and both SQL scripts. They flagged false success from overlapping checkout calls, missing receipt recovery for sold-out listings, and trailing whitespace in the data model doc. The checkout guard now rejects a second pending call and Buyer Profile loads authorized receipts after restart. PostgreSQL confirmed that a same-statement read misses newly inserted order items, so the SDK now reads committed lines separately. A mocked SDK test covers failed receipt reads and idempotent retry completion. The final gate passed after the fixes.

## Needs human

- [ ] Set Sarvam and Groq credentials in the dev project's Edge Function secrets. Use an Android device for the live S2 correction and order query. [Setup §5](SETUP.md#5-edge-function-secrets-phase-2)
- [ ] Put the dev Supabase project URL and public anon or publishable key in the ignored `.env.dev.json`, then sign in to the CLI and link the dev project. Hosted migration application and real S1 wait on this setup. [Setup §4](SETUP.md#4-supabase-phase-1)
- [ ] Use separate seller and buyer sessions for hosted S1, with an admin account or SQL Editor access for the two approvals. [S1 steps](SETUP.md#verify-the-database-locally)

### Later phases and device checks

- [ ] Connect an Android phone via USB, accept its debugging prompt, and install the Hindi and English offline speech packs.
- [ ] Sarvam API key, Groq API key (Phase 2). Wispr partner access is unconfirmed; Sarvam is the default STT.
- [ ] Decide whether Phase 3 adds an in-app approval UI. Phase 1 exposes admin RPCs.
- [ ] Confirm the demo deadline, time zone and judging format. The earlier 21 Nov 2026 date has passed. **Current deadline:** awaiting confirmation.

## Next step

After access is available, follow Setup §4 on the dev project, apply the migrations, and run S1 with separate sessions. Record the hosted result here before marking Phase 1 complete.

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

## Session log (append only, newest last)

- 2026-11-28 — Repo audited, CLAUDE.md, SETUP.md, ROADMAP.md, HANDOFF.md, DECISIONS.md and `prompts/` added. No app code changed.
- 2026-11-28 — Verified the Windows gate and debug APK, fixed Android SDK setup, and updated setup, security, baseline, and Phase 1 docs. Physical device checks and hosted Supabase setup are pending.
- 2026-11-28 — Implemented Phase 1, passed the two-session fake S1 and local PostgreSQL policy and concurrency checks, and left hosted migrations pending.
- 2026-11-28 — Resolved checkout review findings and passed the final offline gate with 25 tests. The project link, hosted migration application, and live S1 are pending.
