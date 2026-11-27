# Voice Architecture

## Current implementation vs. planned integrations

- **Implemented (device-dependent)**: `DeviceSpeechService` wraps `speech_to_text` (`RECORD_AUDIO` permission, Android `RecognitionService` query, prefers `*-IN` locale variants for `en` and `hi`).
- **Implemented (mocked NLU)**: `LocalVoiceAssistant` resolves deterministic English and Hindi patterns (`todayOrders`, `showOrders`, `addProductDraft`, `verificationStatus`, and `normalizeBuyerQuery`) and marks every response `isSimulated: true`.
- **Typed fallback**: `openVoiceSheet` (`lib/src/core/widgets/voice_sheet.dart`) always provides a text field alongside the microphone button.
- **Not yet integrated**: Wispr Flow, Sarvam AI STT/TTS, Azure TTS, and Groq LLM intent extraction. `NoopTextToSpeechService` reports `isAvailable == false`.

## Session states & contracts

Voice sessions follow `VoiceSessionState`:
`idle` -> `listening` -> `processing` -> `confirming` (for mutations) -> `completed` | `failed`.

Interfaces in `lib/src/core/repositories/voice_service.dart`:
- `SpeechCaptureService`: permission checks, language support check, audio capture callbacks.
- `VoiceAssistantService`: `validateCommand`, `parseSellerIntent`, `normalizeBuyerQuery`, `processCommand` returning typed `VoiceResponse` (`intentName`, `parameters`, `confidence`, `requiresConfirmation`, `action`).
- `TextToSpeechService`: optional spoken response playback.

## Safety rules

- LLMs must never generate raw SQL or execute arbitrary client/database actions; intents must map to an allowlisted `VoiceActionType` and validated parameters, with explicit user confirmation (`confirming` state) before mutating shop/product/order records.
