# Decisions

Append new entries at the bottom. Format: context → choice → consequence.

## D1 — Secrets and vendor calls go through Supabase Edge Functions (2026-11-28, proposed)

- Context: the Flutter client cannot hold Sarvam/Groq/TTS keys. The backend runs on Supabase.
- Choice: implement the same contracts (`voice-transcribe`, `voice-interpret`, `actions-execute`, `voice-speak`, checkout RPC) as Supabase Edge Functions plus Postgres RPCs.
- Consequence: one backend to deploy and secure.

## D2 — Demo mode is kept as a first-class fallback (2026-11-28, implemented)

- Choice: `AppConfig` picks Supabase repositories only when `SUPABASE_URL` and `SUPABASE_ANON_KEY` are supplied via `--dart-define-from-file`; otherwise the local repositories run, with a visible "Demo data" label.
- Consequence: the app always runs for judges and in tests with no keys or network.

## D3 — Default sign-in is email + password (2026-11-28, implemented)

- Context: phone OTP requires an SMS provider (cost, DLT registration in India, delay).
- Choice: email + password for Phase 1, email confirmation disabled in the dev project; phone OTP is a later option behind `AuthRepository`.
- Consequence: faster demo path. Revisit if the product needs phone-first for artisans.

## D4 — Sarvam is the default STT; Wispr stays behind its stub (2026-11-28, proposed)

- Context: `WisprSpeechServiceStub` reports unconfigured; partner access is unconfirmed.
- Choice: implement `AudioTranscriptionService` for Sarvam via Edge Function; keep Wispr as an interchangeable provider id.
- Consequence: no demo dependency on a gated API.

## D5 — Supabase Flutter SDK and shared checkout (2026-11-28)

- The Flutter app uses `supabase_flutter` 2.18.3 for Auth session restore, PostgREST and Storage. A separate local store serves the demo and shares device language and mode preferences. The SDK regression test uses the `http` mock transport.
- Shared checkout creates one order per shop. This keeps the seller's order scope and line visibility aligned. The current checkout UI places one listing at a time. A device-local retry key is reused when the buyer retries the same checkout. Committed orders also appear in Buyer Mode → Profile after refresh, including sold-out listings.
- Product media uses a private bucket with short-lived signed URLs. Uploads attach to draft or pending listings. Media editing UI and multi-shop checkout UI are deferred.

## D6 — Voice vendor contracts checked on 2026-11-28

- Sarvam STT uses multipart `POST https://api.sarvam.ai/speech-to-text` with `saaras:v4`. WAV is supported along with other formats. The sync endpoint caps audio at 30 seconds. The REST guide does not state a separate byte cap. Karigar accepts only 16 kHz mono PCM16 WAV with at most 800,000 sample bytes and a 44-byte header, equivalent to 25 seconds. Auto-detection and codemix mode preserve Hindi and English words in one turn. [Sarvam STT REST reference](https://docs.sarvam.ai/api/api-guides-tutorials/speech-to-text/rest-api)
- Groq uses text-only `POST https://api.groq.com/openai/v1/chat/completions` with `openai/gpt-oss-120b` and strict JSON Schema output. The model documentation lists a 131,072-token context and 65,536 maximum output tokens. Karigar caps the transcript and asks for a small response. [Groq structured outputs](https://console.groq.com/docs/structured-outputs) · [Model limits](https://console.groq.com/docs/model/openai/gpt-oss-120b)
- Optional Sarvam TTS uses `POST https://api.sarvam.ai/text-to-speech` with `bulbul:v3`, the bilingual `shubh` voice and MP3 output. The endpoint returns base64 audio and accepts up to 2,500 characters. Karigar limits replies to 400 characters. [Sarvam TTS REST reference](https://docs.sarvam.ai/api/api-guides-tutorials/text-to-speech/rest-api)
- Flutter uses the `record` microphone plugin to stream PCM16 into a bounded in-memory buffer. The app can retain the existing device recognizer and typed path. [record package](https://pub.dev/packages/record)

## D7 — Simulated seller operations and product photography (2026-11-28)

- The in-app reviewer is an admin capability on the existing account. Submitted shops join the seller queue, and pending products join a separate queue. Neither approval grants the other.
- Android uses `image_picker` for camera and gallery. The `image` package decodes, checks, and compresses on a Dart isolate. Reuse the private `product-media` bucket, retaining draft ownership policies and limiting uploads to 512 KiB. [Flutter Image Picker](https://pub.dev/packages/image_picker) · [Dart image library](https://pub.dev/packages/image)
- Earnings windows use Asia/Kolkata and immutable order prices. Khata is sample bookkeeping. A voice payment settles a unique matching outstanding entry, while the typed form can select a specific entry when names and amounts repeat.

## Phase 7 audit merge repair (2026-11-30)

- Context: `95958ca` committed two-sided conflict markers to `main`. The index had no unmerged entries and there was no `MERGE_HEAD`. The owner design is visible in ancestor `e47d865`.
- Choice: use the owner’s Bol Dukaan UI, demo entry, labels and Android icons. Restore functional refresh, accessible category controls and shop links, seller creation and moderation details, and Saathi cancellation and monthly replies. Regenerate EN/HI/MR from the merged ARBs. Retain the existing `com.karigar.teammate` namespace and application ID pending owner confirmation.
- Choice: keep the Phase 7 interpreter, SQL read coverage and earlier documentation entries. Use separate new versions for price and daily quota, with remote filename checks before applying. The owner’s current deployment history is unavailable in this session.
- Choice: keep exact bilingual title matching for confirmed price writes and clarify whenever a title is missing or non-unique. The shop name action uses the existing verification freeze. SQL-derived read summaries go directly to localized client templates.

## D8 — Wispr Flow as an equal keyboard/dictation input path (verified 2026-11-30)

- Context: Karigar ships both a native Sarvam mic path (`saaras:v4`) and a typed command path, and `WisprSpeechServiceStub` remains partner-gated (`D4`). We checked Wispr Flow’s current public documentation instead of assuming its Android behavior.
- Verified from Wispr Flow public docs:
  - **Android capabilities:** Wispr Flow for Android (Android 13+) works as a floating bubble overlay on top of the user’s existing keyboard (e.g., Gboard or Samsung Keyboard), using microphone, "Display over other apps", and Android Accessibility service permissions to insert cleaned/punctuated text into standard text fields rather than replacing the keyboard app.
  - **Hindi & Hinglish:** Flow supports **Hindi** (Devanagari) and **Hinglish** (Romanized Hindi-English code-switching) as mutually exclusive selections in Flow settings.
  - **Developer Voice Interface API:** `platform.wisprflow.ai` documents REST (`/api/v1/dash/api`) and WebSocket (`/api/v1/dash/ws`) endpoints accepting Base64 16 kHz WAV audio, gated behind organization/enterprise approval (`enterprise@wisprflow.ai`). This project has no Wispr API key or partner access.
- Assumed / platform boundary:
  - Because Android text-field/Accessibility insertion does not expose which keyboard or overlay produced the text, Karigar cannot distinguish Wispr Flow dictation from manual typing.
  - Physical Android behavior with Flow’s floating bubble remains to be exercised on-device during the phone demo run.
- Choice: keep `WisprSpeechServiceStub` unconfigured (`isConfigured: false`, `isAvailable: false`) behind `AudioTranscriptionService`, make the Saathi `VoiceSheet` typed path first-class and Flow/IME-friendly (multiline, `autocorrect: false`, `enableSuggestions: false`, `textCapitalization: TextCapitalization.none`, `autofillHints: null`, optional autofocus, configurable pause auto-submit) alongside `"🎙 Saathi mic (Sarvam)"` and `"⌨️ Dictate with Wispr Flow / keyboard"`, and record `ai_usage_events.input_path` as `'sarvam_mic'` or `'typed_or_flow'`.
- Consequence: both input methods run the exact same `voice-interpret` → editable transcript/confirmation → `actions-execute` pipeline with zero unverified Wispr API claims.
## D9 — Phase 7 integration and order references · 2026-11-30

- The repaired main export superseded the old Phase 7 source. It preserves the owner’s Karigar UI and the `com.karigar.teammate` install ID, with 7b and 7c already layered on top. The earlier experimental price migration shares a version with an applied read/usage migration. Its functionality and tests are carried forward under the repaired version. No applied migration is edited.
- The Orders card shows an eight-character reference and details show the full ID. Confirmed transitions resolve the reference against the signed-in seller’s own orders, require a unique match and bind the exact ID to the proposal. Demo orders use their stable local reference.
- A price-only edit sends only the changed price. A stock edit includes the starting stock as an update condition so a checkout during editing cannot silently overwrite the inventory. The editor currently edits the English description and preserves the separate Hindi value.
- Keep the Asia/Kolkata 120-attempt daily quota and leave dictation auto-submit off by default. A physical phone run will cover the optional dictation debounce and short order reference entry.

## D10 — Saathi spoken replies use device speech on playback failure · 2026-11-30

- The connected client calls `voice-speak` directly so it can surface a specific server error and fall back to device speech. Demo Mode starts with device speech.
- Android uses `flutter_tts`. The web adapter calls browser `SpeechSynthesis` directly so **Tap to hear** preserves browser user activation and can handle the browser's error event. The deployment uses the JavaScript web build.

## D11 — Recording demo uses an isolated local marketplace · 2026-11-30

- The recording script stages actions in the client and sends confirmed changes through the local marketplace repositories. Shared catalog and order state let the real checkout and review screens work offline. Seller and product reviews remain independent and run under a separate local demo-admin identity.
- The existing hosted interpreter is available on misses when a seeded seller session is present. Hosted fixture maintenance remains with the dev operator. The logo reset recreates the recording data from local seeds.
