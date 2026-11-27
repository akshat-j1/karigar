# Karigar implementation status

See [CURRENT_STATUS.md](CURRENT_STATUS.md), [VOICE_ARCHITECTURE.md](VOICE_ARCHITECTURE.md), and [BASELINE_VALIDATION.md](BASELINE_VALIDATION.md) for the complete baseline report.

- Buyer Mode and Seller Studio run over shared local repositories (`MarketStore`) with English and Hindi ARB localizations.
- Multi-turn voice contracts (`VoiceSessionState`, `VoiceCapabilityLevel`, `VoiceClarification`, `VoiceConfirmation`, `SpokenAmountGuardrail`), `AudioTranscriptionService`, `WisprSpeechServiceStub`, `PhotoQualityReport`, and Marathi Beta registry metadata are prepared and unit-tested.
- Device speech capture (`DeviceSpeechService`) wraps Android `speech_to_text` with permanent typed fallback; cloud STT (Sarvam/Wispr), Groq intent extraction, Azure TTS, and Supabase persistence are next-stage integrations.
- Static analysis, unit/widget tests, and `flutter build apk --debug` pass; Android hardware/emulator verification is pending an attached device.
