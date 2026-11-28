# Phase 2 — Voice-first Seller Studio

Branch: `phase-2-voice-seller-studio`. Precondition: Phase 1 exit criteria met. Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/VOICE_ARCHITECTURE.md`, `docs/API_CONTRACTS.md`. Follow the slice loop until every exit criterion is ticked.

## Goal

A seller creates a shop and products and navigates by speaking Hindi, English or Hinglish, with confirmations and corrections, through server-side Sarvam STT and Groq intent extraction. Typed path always available. Deliver spine S2.

## Needs from the human

Sarvam and Groq API keys set as Supabase secrets (`docs/SETUP.md` §5). Without them, build against fakes and the deterministic fallback, and mark live checks pending. Before coding any vendor call, fetch that vendor's current docs and verify endpoint, model names, audio format and size limits; record them in `docs/DECISIONS.md`. Do not trust names in the repo docs.

## Slices

1. **Edge Function shared guard** `supabase/functions/_shared/`: verify caller JWT, CORS, payload size/time caps (audio <= 25 s), per-user rate limit, structured errors, no secret or transcript logging.
2. **`voice-transcribe`** → Sarvam. Returns `{transcript, languageCode, latencyMs}`. Unit-test request building and error mapping with a mocked fetch.
3. **Flutter audio recorder adapter** (`record` or equivalent; record the choice) implementing `AudioTranscriptionService` against the function; permission flow; `DeviceSpeechService` stays as fallback. Provider chosen via capability check, never silently faked (the Wispr stub must still report unconfigured).
4. **`voice-interpret`** → Groq with a strict JSON schema output for `SellerIntent`s and slots; deterministic fallback when Groq fails; supports `clarifyToken`, `conversationToken`. Port the existing `LocalVoiceAssistant` rules as the fallback and as test oracle.
5. **Pending actions + `actions-execute`.** Table `pending_actions` (user, intent, payload, HMAC, expires, used_at). Execution only by id + decision; payload is never client-mutable; single-use; checks `auth.uid()`. Server reconciles spoken price/quantity against the raw transcript (`SpokenAmountGuardrail` bounds); mismatch → clarification.
6. **Remote `VoiceAssistantService`** in Flutter calling interpret/execute, falling back to `LocalVoiceAssistant` on offline/error with a visible "simple mode" notice. Fixture tests for Hindi, English, Hinglish utterances (prices like "पच्चीस रुपये", "पचास", "do sau", "twenty five rupees").
7. **Voice create shop and create product.** Slot filling (name, category, price, quantity, short description), spoken clarification, confirmation card with editable transcript and fields, inline correction ("नहीं, बीस नहीं, पच्चीस रुपये") superseding the pending action. Creates pending-review rows through existing repositories. Touch/typed path equivalent.
8. **Voice navigation and queries.** Open orders, saved, products; "how many orders today", earnings today. Responses as text cards.
9. **Optional spoken replies and hands-free.** `TextToSpeechService` implementation behind a provider check (Sarvam or Azure; verify docs), off by default; hands-free per `VoiceSessionConfig` (opt-in, mic muted while speaking, turn/idle caps, escalate to manual after 2 failures). Must degrade silently to text.
10. **Spine S2 check** on a physical device: Hindi create-product with a correction, then the orders query. Record the transcript fixtures that failed and what you changed.
11. **Docs.** `VOICE_ARCHITECTURE.md`, `API_CONTRACTS.md`, `LOCALIZATION.md` capability matrix (only mark Implemented what you verified), `SETUP.md`, `SECURITY.md`.

## Exit criteria

- [ ] Gate green offline (all vendor calls faked in tests).
- [ ] No vendor key or token in client code, assets, logs or git.
- [ ] Every mutating voice intent confirmed server-side, single-use, bounds-checked.
- [ ] Typed fallback works when mic, network or vendor fails.
- [ ] S2 passed on a device (or pending keys/device, with the rest done).
- [ ] `prompts/review-phase.md` run and findings fixed; HANDOFF updated.

Self-loop rules as in `CLAUDE.md`.
