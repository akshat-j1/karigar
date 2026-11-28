# Phase 6 — Integration, testing, hackathon demo

Branch: `phase-6-demo`. Precondition: Phases 1–5 merged. Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/DEMO_GUIDE.md`. Follow the slice loop until every exit criterion is ticked. Freeze new features; only fixes.

## Goal

The complete seller-to-buyer journey works reliably on real devices with safe fallbacks, and a signed Android APK plus a recorded demo exist.

## Slices

1. **Journey test (spine S3).** Seller speaks Hindi → shop and product created → seller confirms → admin approves → product in the buyer's feed → buyer places demo order → seller checks orders by voice. Run it end to end on devices, write the exact script and expected results in `docs/DEMO_GUIDE.md`. Add an automated widget/integration test of the typed equivalent with fakes.
2. **Permissions and security review.** Walk every RLS policy, RPC and Edge Function as each role (anonymous, buyer, seller, other seller, admin). Confirm: no service key in the APK (`apktool`/`strings` check on the built APK), no secrets in git history, rate limits on voice functions, storage policies, `auth.uid()` checks. Record in `docs/SECURITY.md`.
3. **Error handling and fallbacks.** Force each failure (no network, vendor 5xx, mic denied, expired session, out-of-stock race, duplicate submit) and verify a clear localized message and a working typed/touch alternative. Demo mode and "simple mode" fallbacks verified.
4. **Bug bash.** Triage list in HANDOFF; fix by severity; add a regression test per fix.
5. **Demo data and reset.** Seed script for a clean demo project (approved seller, a few approved products, an admin, a buyer) and a documented reset; all sample content labeled.
6. **Release build.** Create keystore (`docs/SETUP.md` §7), wire `key.properties`, build `flutter build apk --release --dart-define-from-file=.env.dev.json`, install on a clean device, verify cold start and the journey. Keep the application id.
7. **Recording and handoff.** Record the demo (screen + voice); note device, build, and script. Final `CURRENT_STATUS.md`, `README.md`, `HANDOFF.md`, known issues list.

## Exit criteria

- [ ] Gate green; journey test passes; spine S3 recorded on a real device.
- [ ] Release APK signed with a non-debug key and tested on a clean install.
- [ ] Security checklist complete; no secrets in APK or history.
- [ ] Every failure mode in slice 3 has a user-visible fallback.
- [ ] `prompts/review-phase.md` run on the whole repo; HANDOFF final.

Self-loop rules as in `CLAUDE.md`.
