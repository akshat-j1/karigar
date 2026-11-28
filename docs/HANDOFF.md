# Handoff log

Single source of truth for "where are we". Read first, update last. Keep it short and true.

## Snapshot

- **Date:** 2026-11-28
- **Current phase:** Pre-Phase 1 (baseline verification)
- **Current slice:** 0.1 — run `prompts/00-audit-and-baseline.md` on a machine with Flutter and confirm the gate
- **Baseline commit:** `20c9f90` (from the roadmap; the audited zip had no `.git`, so verify with `git log`)
- **Gate (format + analyze + test):** NOT re-run yet (previous developer reported all green: 17 tests)
- **Device-verified:** no (no Android device/emulator was attached in the baseline)
- **Backend:** none. Local demo repositories only (`isDemo = true`)
- **Supabase project linked:** no · **Edge Function secrets set:** none · **`.env.dev.json` present locally:** no

## What works now (per CURRENT_STATUS.md, unverified by me)

Welcome → English/Hindi → Buyer feed (search, categories, saved) → product detail → demo checkout → Seller Studio (demo orders, metrics, typed/device-speech commands) → restart persistence.

## In progress

(nothing yet)

## Blocked / Needs human

- [ ] Create Supabase project and share URL + anon key into local `.env.dev.json` (Phase 1). See `docs/SETUP.md` §4.
- [ ] Sarvam API key, Groq API key (Phase 2). Wispr partner access is unconfirmed; Sarvam is the default STT.
- [ ] Decide: sign-in method. Default assumption = email + password (phone OTP needs an SMS provider).
- [ ] Decide: admin approval UI in-app (default assumption) vs Supabase dashboard only.
- [ ] Confirm hackathon/demo deadline and judging format (earlier plan listed 21 Nov 2026; roadmap says "hackathon demo" without a date). Put the date here: ____

## Next step

Run `prompts/00-audit-and-baseline.md`, then start `prompts/01-phase1-backend-auth.md` on branch `phase-1-backend-auth`.

## Phase checklist

- [ ] 0 Baseline verified
- [ ] 1 Authentication and shared backend · spine S1
- [ ] 2 Voice-first Seller Studio · spine S2
- [ ] 3 Seller verification and business tools
- [ ] 4 Pinterest-style buyer marketplace
- [ ] 5 Multilingual expansion and polish
- [ ] 6 Integration, testing, hackathon demo · spine S3

Slice-level checklists live in each phase prompt and in `docs/ROADMAP.md`. Tick them here as they complete.

## Session log (append only, newest last)

- 2026-11-28 — Repo audited, CLAUDE.md, SETUP.md, ROADMAP.md, HANDOFF.md, DECISIONS.md and `prompts/` added. No app code changed.
