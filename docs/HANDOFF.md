# Handoff log

Single source of truth for "where are we". Read first, update last. Keep it short and true.

## Snapshot

- **Date:** 2026-11-28
- **Current phase:** Phase 1 on `phase-1-backend-auth`
- **Current slice:** Marketplace schema and independent access checks.
- **Baseline commit:** `20c9f90` verified in Git history. Onboarding kit committed as `973e63c`.
- **Gate (format + analyze + test):** Passed 2026-11-28 on Windows. Pub get succeeded, formatting checked 46 files with zero changes, analyzer found zero issues, and all 17 tests passed.
- **Android:** Doctor passes, all licenses are accepted, and the debug APK built. ADB listed no physical device. The demo walkthrough and speech packs still need verification on a phone.
- **Backend:** none. Local demo repositories only (`isDemo = true`)
- **Supabase project linked:** no · **Edge Function secrets set:** none · **`.env.dev.json`:** ignored local template with placeholders. Supabase CLI 3.4.0 is installed and needs account sign-in.

## What works now

The automated suite covers the Buyer Mode → demo checkout → Seller Studio flow, typed voice fallback, language switching, and restart persistence. The [baseline audit](BASELINE_VALIDATION.md) records source findings and device status.

## In progress

1. Define the shared schema and enable row-level security as each table is created.
2. Keep seller approval, listing moderation, and stock checks independent.
3. Verify the database migrations on a disposable database when available.

## Blocked / Needs human

- [ ] Sign in to Supabase from VS Code with `npx.cmd supabase login`, select the dev project's organization, and put its URL and public client key into local `.env.dev.json`. See `docs/SETUP.md` §4.
- [ ] Restore Claude Code authentication or its configured API endpoint to run the next prompt in Claude. The audit attempt ended with `ConnectionRefused`, and a retry without the endpoint override found no signed-in account. The Windows gate and source audit were completed directly.
- [ ] Connect an Android phone via USB, accept its debugging prompt, and install the Hindi and English offline speech packs.
- [ ] Sarvam API key, Groq API key (Phase 2). Wispr partner access is unconfirmed; Sarvam is the default STT.
- [ ] Decide: sign-in method. Default assumption = email + password (phone OTP needs an SMS provider).
- [ ] Decide: admin approval UI in-app (default assumption) vs Supabase dashboard only.
- [ ] Confirm the demo deadline, time zone and judging format. The earlier 21 Nov 2026 date has passed. **Current deadline:** awaiting confirmation.

## Next step

Continue with the schema, RLS policies, and order RPC migrations. The app still uses its local repositories until the Supabase repository bootstrap is wired.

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

## Session log (append only, newest last)

- 2026-11-28 — Repo audited, CLAUDE.md, SETUP.md, ROADMAP.md, HANDOFF.md, DECISIONS.md and `prompts/` added. No app code changed.
- 2026-11-28 — Verified the Windows gate and debug APK, fixed Android SDK setup, and updated setup, security, baseline, and Phase 1 docs. Physical device checks and hosted Supabase setup are pending.
