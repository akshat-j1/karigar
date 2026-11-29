# Voice Architecture

## Voice design patterns

Karigar's Flutter contracts support these voice patterns:

1. **Three progressive interaction levels (`VoiceCapabilityLevel`)**:
   - `basicCommand`: Single-turn command/search with typed fallback (active locally).
   - `multiTurnAssistant`: Slot filling via `clarifyToken`, inline corrections such as “नहीं, बीस नहीं, पच्चीस रुपये”, and order or earnings text cards. The server carries approved slots through a rotating `conversationToken`. Full transcript edits derive the slots again.
   - `handsFreeConversation`: Strictly opt-in (`VoiceSessionConfig.handsFreeEnabled == false` by default), with mic mute during `VoiceSessionState.speaking`, `280ms` echo-tail delay, turn/idle caps (`maxHandsFreeTurns = 12`, `maxHandsFreeIdleTurns = 2`), and automatic escalation to `VoiceSessionState.manual` after `maxFailuresBeforeManual = 2`.
2. **State machine (`VoiceSessionState`)**:
   `idle` -> `listening` -> `transcribing` -> `interpreting` -> (`clarifying` | `confirming`) -> `executing` -> `speaking` -> `completed` | `cancelled` | `failed` | `manual`.
3. **Mandatory safeguards & editable transcripts**:
   - All mutating `SellerIntent`s (`createShop`, `createProduct`, `publishProduct`, `updateProductPrice`, `updateStock`, `recordPurchase`, `recordPayment`, `recordReceivable`) set `requiresConfirmation == true`.
   - `SpokenAmountGuardrail` enforces production bounds (`maxRupees = 10,000,000`, `maxQuantity = 100,000`). Spoken prices, quantities, and partial payments must be reconciled server-side against the raw transcript and executed via single-use HMAC-signed confirmation tokens (`pending_actions`).
   - Touch controls, editable transcripts (`isTranscriptEditable == true`), and typed commands remain permanently available (`openVoiceSheet`).

## Seller price edits in Phase 7

- `updateProductPrice` stages the selected seller's listing and a spoken or typed whole-rupee price for review. For example, say “कटोरा की कीमत दो सौ कर दो” or type `product: Bowl` and `price: 200` on separate lines. The assistant asks for a title when it cannot identify one listing.
- The review shows the product and price. A correction supersedes its pending ID. On confirmation, SQL checks ownership and updates only the price. The same transaction records the outcome and a payload hash in `saathi_audit_log`. The local demo continues to simulate voice writes.

## Speech capture and interpretation in Phase 2

- **Capture.** `record` streams mono 16 kHz PCM16 to a bounded in-memory WAV buffer. The verified byte and duration limits are enforced again at `voice-transcribe`. When the configured provider is unavailable, the capture adapter can use the Android recognizer. The typed transcript remains available. Wispr reports unconfigured.
- **Interpretation.** `voice-interpret` validates Groq's strict output against the transcript and uses deterministic rules when Groq is unavailable. If the Edge Function is unreachable, Flutter uses `LocalVoiceAssistant` for read-only help and shows Simple mode. Typed forms remain available for writes.
- **Confirmation.** The server rotates the proposal after every clarified or edited turn. A verified HMAC, the signed-in owner, and a database row lock protect execution. The SQL transaction applies the same pending defaults as the typed repositories.
- **Optional audio.** Seller Studio → Shop offers spoken replies and hands-free independently. Both default off. Playback waits for microphone cancellation, and hands-free adds a short echo delay before listening again. Sessions cap recording duration, turns and consecutive idle turns. Two capture failures return control to explicit mic or text input.
- **Verification.** Offline fixtures cover spoken ₹25, ₹50, `do sau`, `twenty five rupees`, revised confirmations, and typed fallback. Live vendor calls, pronunciation, microphone behavior, and playback are pending device and credential verification.
