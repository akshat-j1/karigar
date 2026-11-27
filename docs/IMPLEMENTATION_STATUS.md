# Karigar implementation status

See [CURRENT_STATUS.md](CURRENT_STATUS.md) and [BASELINE_VALIDATION.md](BASELINE_VALIDATION.md) for the full baseline audit and validation report.

- Buyer Mode and Seller Studio are implemented as distinct experiences over shared local repositories (`MarketStore`).
- English (`app_en.arb`) and Hindi (`app_hi.arb`) ARB localizations, locale-aware INR formatting, and mode/language persistence are verified.
- Voice input wraps Android `speech_to_text` (`DeviceSpeechService`) with a typed fallback and deterministic local command handling (`LocalVoiceAssistant`).
- Authentication, seller onboarding, product submission/moderation workflows, multi-item cart UI, Supabase persistence, and cloud STT/LLM/TTS are future milestones.
- `flutter analyze`, 11 automated unit/widget tests, and `flutter build apk --debug` pass; physical/emulator Android device checks are pending because no Android device is attached.
