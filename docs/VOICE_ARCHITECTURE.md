# Voice Architecture

## Lessons adapted from Bol Dukaan (`bol-dukaan` web app)

Source-level audit of `https://github.com/akshat-j1/bol-dukaan` identified proven server-side patterns that Karigar's Flutter contracts now support without importing browser-only code (`MediaRecorder`, `AudioContext`/`AnalyserNode`, `window.SpeechRecognition`, `SpeechSynthesis`, HTML `<canvas>`):

1. **Three progressive interaction levels (`VoiceCapabilityLevel`)**:
   - `basicCommand`: Single-turn command/search with typed fallback (active locally).
   - `multiTurnAssistant`: Slot-filling clarification (`clarifyToken`), inline corrections (`"नहीं, बीस नहीं, पच्चीस रुपये"` via `supersedesPendingActionId`), pronoun context (`conversationToken`), and structured business summary cards (`VoiceMetricCard`).
   - `handsFreeConversation`: Strictly opt-in (`VoiceSessionConfig.handsFreeEnabled == false` by default), with mic mute during `VoiceSessionState.speaking`, `280ms` echo-tail delay, turn/idle caps (`maxHandsFreeTurns = 12`, `maxHandsFreeIdleTurns = 2`), and automatic escalation to `VoiceSessionState.manual` after `maxFailuresBeforeManual = 2`.
2. **State machine (`VoiceSessionState`)**:
   `idle` -> `listening` -> `transcribing` -> `interpreting` -> (`clarifying` | `confirming`) -> `executing` -> `speaking` -> `completed` | `cancelled` | `failed` | `manual`.
3. **Mandatory safeguards & editable transcripts**:
   - All mutating `SellerIntent`s (`createShop`, `createProduct`, `publishProduct`, `updateProductPrice`, `updateStock`, `recordPurchase`, `recordPayment`, `recordReceivable`) set `requiresConfirmation == true`.
   - `SpokenAmountGuardrail` enforces production bounds (`maxRupees = 10,000,000`, `maxQuantity = 100,000`). Spoken prices, quantities, and partial payments must be reconciled server-side against the raw transcript and executed via single-use HMAC-signed confirmation tokens (`pending_actions`).
   - Touch controls, editable transcripts (`isTranscriptEditable == true`), and typed commands remain permanently available (`openVoiceSheet`).

## Speech provider interchangeability

- **Implemented (device-dependent)**: `DeviceSpeechService` (`SpeechProviderId.device`, wraps Android `speech_to_text` with `RECORD_AUDIO` and `RecognitionService` query).
- **Implemented (mocked local NLU)**: `LocalVoiceAssistant` classifies buyer queries and seller intents deterministically (`isSimulated: true`), marking mutating commands with `VoiceResponseKind.confirmation`.
- **Contract-ready for server STT**: `AudioTranscriptionService` supports uploading native mobile audio clips (`<= 25s`, AAC/M4A/WAV/Opus) to authenticated backend endpoints (`/api/voice/transcribe` -> Sarvam `saaras:v4` or future partner STT).
- **Wispr Flow stub**: `WisprSpeechServiceStub` (`SpeechProviderId.wispr`) honestly reports `isConfigured: false` until partner API credentials exist; it never fabricates transcripts.
- **TTS boundary**: `NoopTextToSpeechService` reports `isAvailable == false` until Azure Neural TTS (`/api/voice/speak`) or Sarvam TTS is wired.
