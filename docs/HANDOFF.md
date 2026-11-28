# Handoff log

Single source of truth for "where are we". Read first, update last. Keep it short and true.

## Snapshot

- **Date:** 2026-11-28
- **Current phase:** Phase 1 on `phase-1-backend-auth`
- **Current slice:** Final phase review and hosted S1 handoff.
- **Baseline commit:** `20c9f90` verified in Git history. Onboarding kit committed as `973e63c`.
- **Gate (format + analyze + test):** Phase 1 slice 10 passed 2026-11-28 on Windows. Offline pub get succeeded, formatting checked 60 files with zero changes, analyzer found zero issues, and all 23 tests passed.
- **Android:** Doctor passes, all licenses are accepted, and the debug APK built. ADB listed no physical device. The demo walkthrough and speech packs still need verification on a phone.
- **Backend:** Supabase adapters, five numbered migrations, and RLS scripts are available locally. Demo mode uses local repositories with no keys.
- **Supabase project linked:** no · **Migrations pushed:** no · **Edge Function secrets set:** none · **`.env.dev.json`:** ignored placeholders.

## What works now

The offline suite covers email auth with fakes, the typed S1 journey, the demo checkout and voice fallback, and language/mode persistence. Seller Studio reads order item snapshots even after products sell out. Native PostgreSQL passed the marketplace and media SQL assertions with minimal Auth and Storage schema fixtures. Two simultaneous database connections verified the last-unit stock lock and idempotent retries.

## S1 verification · 2026-11-28

1. Seller A signed up through the widget test and created “River Studio” and a one-unit listing with the typed forms. Both entered pending review and the listing appeared in Seller Studio.
2. Buyer B signed into a separate session against the shared fake backend. The feed was empty before review and stayed empty after only the shop was approved. The listing appeared after product approval and refresh.
3. Buyer B placed a simulated-payment order. The listing sold out and left the buyer feed. Seller A refreshed Orders and saw the title and ₹250 price from the stored line.
4. The no-key demo journey, email confirmation prompt, session restore, sign-out, and language/mode restore passed.

**real-backend S1: pending credentials.** Live Auth, PostgREST and the Storage API still need verification against a Supabase project.

## In progress

1. Compare the full Phase 1 diff with the exit criteria using the independent review prompt.
2. Resolve findings and rerun the offline gate and credential scan.
3. Keep hosted S1 pending until the dev project and client configuration are available.

## Needs human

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

## Session log (append only, newest last)

- 2026-11-28 — Repo audited, CLAUDE.md, SETUP.md, ROADMAP.md, HANDOFF.md, DECISIONS.md and `prompts/` added. No app code changed.
- 2026-11-28 — Verified the Windows gate and debug APK, fixed Android SDK setup, and updated setup, security, baseline, and Phase 1 docs. Physical device checks and hosted Supabase setup are pending.
- 2026-11-28 — Implemented Phase 1, passed the two-session fake S1 and local PostgreSQL policy and concurrency checks, and left hosted migrations pending.
