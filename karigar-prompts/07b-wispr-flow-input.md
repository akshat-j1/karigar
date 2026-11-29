# Phase 7b — Make Saathi work great with Wispr Flow dictation (no API needed)

Branch: continue on `phase-7-saathi` after slices S1–S6 are done. Read `AGENTS.md`, `CLAUDE.md` (Codex: read both; `AGENTS.md` imports the rules), `docs/HANDOFF.md`, `lib/src/core/widgets/voice_sheet.dart`, `lib/src/features/backend/voice/wispr_speech_stub.dart`, `docs/VOICE_ARCHITECTURE.md`. Follow the slice loop in `CLAUDE.md`.

## Context
This hackathon is a Wispr Flow event. We have **no verified Wispr transcription API**, so we must not claim a Wispr API integration. What we can do honestly: Wispr Flow works as a dictation keyboard / system-wide dictation, so Saathi's text input should be a first-class, Flow-friendly path alongside our own Sarvam mic path. Do not assume Flow's Android capabilities; check Flow's current public docs and record what is verified vs. assumed in `docs/DECISIONS.md`.

## Slices
1. **Flow-friendly input.** In the Saathi sheet, make the typed command field a first-class "speak with your keyboard" path: large, auto-focus option, multiline, Hindi/Hinglish/English IME-friendly (no autocorrect/capitalization interference, `TextInputType.multiline`, proper `autofillHints`/`enableSuggestions` choices), and **auto-submit on a dictation pause or explicit send** (configurable). The same transcript → `voice-interpret` → confirmation pipeline applies; all safety rules unchanged (editable transcript, confirmation, spoken-amount guardrail).
2. **Two voice paths, one pipeline.** UI makes both visible and equal: "🎙 Saathi mic (Sarvam)" and "⌨️ Dictate with Wispr Flow / keyboard". Record the path used in `ai_usage_events` (`input_path = sarvam_mic | typed_or_flow`) without claiming which keyboard was used.
3. **Provider interface stays switchable.** Keep `WisprSpeechServiceStub` reporting "unconfigured". If organizers provide an official API/credits, add an adapter behind the existing STT interface with a config switch; until then no Wispr API claims anywhere (UI, README, video).
4. **Docs + demo.** In `docs/DEMO_GUIDE.md` add a 20-second demo beat using Flow dictation on the phone for one Hindi/Hinglish command, plus a README line: "Works with Wispr Flow dictation as an input method; native Sarvam mic path for hands-free." Tests: widget tests for the typed path auto-submit and for transcript editability.

## Exit criteria
- [ ] Gate green with real output in HANDOFF.
- [ ] Both input paths run the same confirmed, audit-logged pipeline.
- [ ] No unverified Wispr claims anywhere; `DECISIONS.md` states what was verified.
