# Phase 9H — Hackathon ship: freeze, harden, release, record, submit

Branch: `phase-9h-ship` from the merged `main` (Phases 7 and 8 merged, or whatever is merged by the freeze). Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/DEMO_GUIDE.md`, `docs/SECURITY.md`, `docs/SETUP.md`. **Feature freeze: only fixes.** Follow the slice loop in `CLAUDE.md`.

## Goal
A judge can understand, try and believe Karigar in 3 minutes: a signed APK, a hosted web build, a 90-second demo video, and an honest written submission.

## Slices
1. **Spine on real devices.** Run the S3 journey with Saathi (see `docs/SAATHI_DEVICE_SCRIPT.md`): Seller Hindi voice → shop → product (+photo suggestions) → confirm → admin approves seller + product → buyer feed → demo order → seller asks "आज कितने ऑर्डर आए?". Write the final exact script with expected results in `docs/DEMO_GUIDE.md` (90-second version and 3-minute version). Human reports device results; fill `DEVICE_TEST_LOG.md` only with what they report.
2. **Security sanity (hackathon scope).** No secrets in APK/web build/git history (`strings`/`apktool` on the release APK, `grep` on `build/web`, `git log -p` search for key patterns); RLS suites green; every Edge Function rejects unauthenticated calls; confirm rate limits + daily AI quota active; `never`-class actions refused. Record in `docs/SECURITY.md`. If `karigar-dev` is used for judging, rotate any key that was ever pasted in chat/logs.
3. **Failure drills.** Airplane mode, mic denied, provider down (unset a secret), expired session, double-tap confirm. Each must show a localized message and a working typed path. Add a regression test per bug fixed.
4. **Release build.** Create upload keystore (outside git), `android/key.properties`, `flutter build apk --release --dart-define-from-file=.env.dev.json` (keep the application id), install on a clean device, cold-start check, run the 90-second script. Also build and deploy the Flutter **web** build to a free static host over HTTPS (mic requires HTTPS) as a judge-friendly link; confirm the demo works in Chrome on a phone and a laptop. Never put server keys in either build.
5. **Demo data + reset.** `scripts/demo_karigar_dev.sh reset && seed` produces: approved seller, 3–4 approved products with good photos, an admin, a buyer, a few demo orders. All labelled demo. Re-run immediately before recording and before submitting.
6. **Record.** 90 s video: 10 s problem (artisan who can't type/English-navigate dashboards), 60 s live Hindi flow on a real phone (screen + audio), 20 s "what's real vs simulated" (demo checkout labelled; confirmation + audit log; numbers from SQL). Fallback: a pre-recorded clean take. Do not show `.env`, Supabase secrets, or passwords.
7. **Submission pack.** Update `README.md` with: one-paragraph pitch, theme + the real problem, architecture diagram (Flutter → Supabase Edge Functions → Sarvam STT / Groq / Sarvam TTS; RLS; confirmation tokens), how to run (demo mode needs no keys), links (APK, web, video), **measured** latency and tokens/task from `ai_usage_events` (label anything unmeasured as an estimate), an "Honest limits" section (simulated payments, Marathi beta, Wispr/Azure not integrated, device coverage), and a roadmap (OTP, moderation, real payments). Final `CURRENT_STATUS.md` and `HANDOFF.md`.
8. **Independent review.** Run `prompts/review-phase.md` in a fresh session on the whole branch; fix blockers.

## Exit criteria
- [ ] Release APK signed with a non-debug key, clean-install tested; web link works.
- [ ] 90 s demo recorded on real hardware; fallback recording exists.
- [ ] Security checklist done; no secrets in builds or history.
- [ ] README/submission text matches reality (nothing simulated presented as real; no unverified Wispr/Azure claims).
- [ ] Demo data reset and re-seeded within the last hour before submitting.

**Submit by Mon 22:00 IST; 1.5 h buffer before the deadline.** Self-loop rules as in `CLAUDE.md`.
