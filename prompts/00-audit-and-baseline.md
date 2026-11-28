# 00 — Audit the repo and lock the baseline

You are the lead engineer taking over Karigar. Do not add features. Goal: know exactly what is true, correct the docs, and leave the next developer a verified starting point.

## Do, in order

1. Read `CLAUDE.md`, `AGENTS.md`, `docs/HANDOFF.md`, `docs/ROADMAP.md`, `docs/SETUP.md`, and every other file in `docs/`.
2. Check the toolchain: `flutter --version`, `flutter doctor -v`, `java -version`, `git status`, `git log --oneline -5` (expect baseline commit `20c9f90`; if absent, record what you find).
3. Run the gate: `flutter pub get`, format check, `flutter analyze`, `flutter test`. Record exact results (test count, failures). If anything fails, fix only what is needed to get green, in a separate `fix:` commit.
4. Run `flutter build apk --debug`. If a device is attached (`adb devices`), install and launch it, and walk the flow in `docs/DEMO_GUIDE.md`; note anything that crashes or looks wrong. If no device, say so.
5. Audit the code against the docs. Use subagents for breadth if available (one for `lib/src/core`, one for `features/`, one for `test/` and Android config). Verify, do not assume, these claims and the "Known gaps" list in `CLAUDE.md`:
   - seller screens are hard-wired to `MarketStore.sellerName`;
   - orders are matched by shop name, not id;
   - repositories expose sync snapshots plus async methods;
   - mutating voice intents require confirmation;
   - no secrets exist in code, assets or git history (`git log -p` grep for key-like strings);
   - ARB en/hi key parity and remaining inline strings;
   - Android manifest permissions and release signing.
6. Look for risks the docs do not mention: dependency pins that look wrong (`material_ui` is an unusual package; confirm it resolves and is the intended UI package), deprecated APIs, dead code, tests that assert too little.
7. Correct `CLAUDE.md` where reality differs (commands, versions, gaps). Make scoped edits only. Update `docs/BASELINE_VALIDATION.md` with today's results.
8. Update `docs/HANDOFF.md`: gate result with date, device status, confirmed gaps, the proposed Phase 1 slice order, and anything under "Needs human".
9. Commit: `docs: verify baseline and update handoff`.

## Output

A short report: gate result, device status, confirmed vs disproved gaps, new risks, assumptions you made, and the first three Phase 1 slices. Stop after the report. Do not start Phase 1.
