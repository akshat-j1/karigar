# Phase 5 — Multilingual expansion and polish

Branch: `phase-5-polish`. Precondition: Phases 2–4 functionally complete. Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/LOCALIZATION.md`. Follow the slice loop until every exit criterion is ticked.

## Goal

Complete Hindi and English everywhere, add Marathi (then other languages only as verified), improve animation, accessibility and performance, and test on real Android devices, especially voice.

## Slices

1. **String audit.** List every user-visible string not coming from ARB (`Text('...')`, `store.t(...)`, error messages, voice responses, server error codes mapped to messages). Migrate to ARB; en/hi key parity test (fail the suite if keys differ).
2. **Marathi.** Add `app_mr.arb`, `mr` in `LanguageCapabilities.supportedUiLocales`/`uiSelectable`, language menu entry, localized voice responses. Flag the translation "needs native-speaker review" in `LOCALIZATION.md`; do not claim STT/AI/TTS capability for `mr` until each is verified against vendor docs and tested.
3. **Capability matrix.** Make the four capabilities (UI, STT, AI, TTS) per language data-driven and truthful; UI hides voice entry points a language does not support and keeps typed input.
4. **Further languages** (`kn`, `ta`, `te`, `bn`, `gu`, `ml`): only as many as fit, one at a time, each with ARB, font/rendering check, and capability verification. Otherwise leave as Planned.
5. **Animation.** Purposeful transitions (feed → product hero, mic listening state, confirmation card); honor reduced-motion (`MediaQuery.disableAnimations`).
6. **Accessibility.** Semantics labels (also in Hindi), 48 dp touch targets, contrast, text scale 1.3–2.0 without overflow, screen-reader pass on the main journeys.
7. **Performance.** Profile on a mid-range device: frame times in feed scroll, image memory, cold start; fix hot spots (`const`, lazy lists, image sizing, rebuild scope). Record before/after numbers.
8. **Real-device voice testing.** At least two physical Android devices (different vendors/OS versions if possible): permission flows, offline, noisy room, Hindi/English/Hinglish phrases, cloud STT vs device STT. Log results in `docs/DEVICE_TEST_LOG.md` (device, OS, phrase, result, fix).

## Exit criteria

- [ ] Gate green; ARB parity test in place.
- [ ] No hard-coded user-visible strings left in `lib/src`.
- [ ] Capability matrix matches what was actually verified.
- [ ] Device test log has real entries; failures either fixed or listed in HANDOFF.
- [ ] `prompts/review-phase.md` run and findings fixed; HANDOFF updated.

Self-loop rules as in `CLAUDE.md`.
