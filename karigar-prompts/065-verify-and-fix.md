# Phase 6.5 — Verify what exists, fix what's broken (HACKATHON MODE, time-box 90 min)

Branch: `phase-6.5-verify` from `main`. Read `CLAUDE.md`, `AGENTS.md`, `docs/HANDOFF.md`, `docs/CURRENT_STATUS.md`, `docs/DEVICE_TEST_LOG.md`. Follow the slice loop in `CLAUDE.md`.

## Context
We submit a hackathon build within ~24 h. The brief is "one core flow end to end, voice-first". Phase 6 reports many green automated tests but **no real-device or live-voice verification**. Do NOT build new features and do NOT rebuild anything that works. Goal: know exactly what works, fix release-blockers on the spine, and record the truth.

The spine we must protect:
Seller Hindi voice → shop + product created (after confirmation) → admin approves seller and product → product visible in buyer feed → buyer demo order → seller asks "आज कितने ऑर्डर आए?" and gets the real answer.

## Slices
1. **Environment + gate.** Confirm Flutter/Dart/Deno toolchain. Run: `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `deno test --no-check supabase/functions`. Paste real output into HANDOFF. If `.env.dev.json` is missing, list exactly what the human must provide (names only, never values) and continue in demo mode.
2. **Backend reality check.** (Skip any step you lack credentials for; mark it "Needs human".) `supabase link` to `karigar-dev`; list secret NAMES only (`supabase secrets list`) and confirm `SARVAM_*`, `GROQ_*`, HMAC secret exist; confirm all 5 functions are deployed and respond (`voice-capabilities` unauthenticated call must be refused; authenticated must succeed); run the 5 SQL suites. Record results.
3. **Feature audit matrix.** Create `docs/FEATURE_AUDIT.md`: one row per capability in `docs/PRODUCT_SPEC.md` / the product doc's §2 table (create shop, add product, edit price, update stock, check orders, check sales, check earnings, manage khata, edit shop, business Q&A, buyer feed, search, product detail, storefront, follow, cart, demo checkout, order history, admin approvals, TTS, STT, camera, photo coaching). Columns: *Typed path on real backend / Voice path / Status (Works E2E · Partial · Demo-only · Missing) / Evidence (test name, command output or file:line)*. Evidence must be something you ran or read, not HANDOFF prose. Specifically verify and report on:
   - `updateProductPrice` appears in `intents` but not in `MutationIntent` in `supabase/functions/_shared/intents.ts` — can a price edit by voice actually execute end to end?
   - Which intents have real SQL behind them vs `LocalVoiceAssistant` only.
   - Whether sales summary / money received / outstanding are distinguished (never label sales as profit).
   - Whether `ai`/voice calls log tokens or latency anywhere.
4. **Web smoke of the spine** (if no phone yet): run the Chrome flow in `docs/DEMO_GUIDE.md` against `karigar-dev` using `scripts/demo_karigar_dev.sh reset && seed`. Note every deviation.
5. **Device prep for the human.** You cannot touch the phone. Produce `docs/DEVICE_RUN_SHEET.md`: a one-page, numbered checklist of ≤ 12 steps (install APK, grant mic, 5 Hindi utterances with expected results, camera, airplane-mode fallback). Include the exact `adb` commands and the APK build command with `--dart-define-from-file=.env.dev.json`. Leave `DEVICE_TEST_LOG.md` as Pending until a human reports results — never mark a device test passed yourself.
6. **Fix release-blockers only.** Triage list in HANDOFF (blocker / should / nit). Fix blockers on the spine with a regression test each. Park everything else.
7. **Roadmap sync.** Update `docs/ROADMAP.md`, `CLAUDE.md` roadmap line and `prompts/README.md` to add phases 6.5–10 and copy in `07-saathi.md`, `08-photo-studio.md`, `09-hackathon-ship.md`, `10-post-hackathon-phase9-10.md` (the human will drop them into `prompts/`).

## Exit criteria
- [ ] Gate output pasted in HANDOFF with date.
- [ ] `docs/FEATURE_AUDIT.md` complete, every row has evidence.
- [ ] `docs/DEVICE_RUN_SHEET.md` exists.
- [ ] Spine blockers fixed or listed under "Needs human".
- [ ] HANDOFF says plainly: what works, what is partial, what is missing, what is blocked.

Stop and ask only for: missing credentials, destructive operations, or three failed attempts on the same check. Otherwise keep looping. Hard stop at 90 minutes of work — write HANDOFF and finish.
