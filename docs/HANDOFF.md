# Karigar Developer Handoff Log

## Independent voice bug-fix pack audit · 2026-12-01

- Verified and repaired confirmed shop metadata, numeric slot validation, route refusal auditing, in-flight mic cancellation, local listing refresh, cart decreases after a stock drop, startup recovery, and buyer search and category filters.
- Local rehearsal matched all 13 script turns in English and Hindi. The demo draft survived a language switch. Seller confirmation and separate approval preceded the buyer feed and checkout.
- The invalid-confirmation matrix rejected and audited all 40 probes without a write call. The navigation corpus passed 40 established and 20 independent utterances.
- The audit adds one migration, `20261201000200_voice_shop_details.sql`. Deploy the backend runtime from `7a5ccfe2ff2ac02e3c98e45de224fbb4bbe58f04` only after the owner reviews the hosted dry run.

### Final gate output

```text
Formatted 123 files (0 changed) in 1.52 seconds.
No issues found! (ran in 5.5s)
00:37 +129: All tests passed!
ok | 33 passed | 0 failed (1s)
deno check exit 0 over 25 TypeScript files
Applied 29 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql
```

[Baseline and full command output](AUDIT_BUGFIX_PACK.md#raw-gate-output)

### Needs human

- Review backups and dry run, deploy to the intended Supabase project, then run the authenticated smoke tests for count, shop name, TTS audio, price confirmation and auditing. [Hosted checklist](HOSTED_APPLY_PHASE7.md)
- Verify the current APK manifest and phone microphone, Hindi voice, TTS playback, silence timeout and Wispr Flow. Automatic approval review rejected a fresh APK build under the audit's no-rebuild instruction. No physical Android device was connected. [Phone checklist](SAATHI_DEVICE_SCRIPT.md)
- The authenticated phone recording remains no-go until hosted and device checks pass. [Independent audit](AUDIT_BUGFIX_PACK.md)

## Audit Prompt 5 · Seller voice navigation, allowlist hardening, and disambiguation · 2026-12-01

- **Gap fixes verified against existing Phase 7c foundation:**
  - **Edge intent + allowlist parity:** Added Hinglish navigation phrases (`orders dikhao`, `orders kholo`, `khata kholo`, `peeche jao`, `home`, `shop edit karo`, `kulhad ka price badlo`, `madad`, plus `"admin panel kholo"` -> `approveSeller` refused & audited while keeping `"open secret admin page"` -> `unknown` and existing `showOrders` fixture labels intact) in [`intents.ts`](../supabase/functions/_shared/intents.ts#L340) and [`handler.ts`](../supabase/functions/voice-interpret/handler.ts#L459).
  - **Local fallback + disambiguation:** Added matching Hinglish navigation/price-edit/help phrases in [`seller_destination.dart`](../lib/src/core/contracts/seller_destination.dart) and [`local_voice_assistant.dart`](../lib/src/features/backend/voice/local_voice_assistant.dart). On multi-match product navigation (`_resolveProductCandidates`), [`seller_home.dart`](../lib/src/features/seller/seller_home.dart) opens `"Which product?"` with tappable `ActionChip`s; on single-product navigation, focuses the product editor directly (with price-field focus when requested); shows brief confirmation SnackBars for destination transitions; and expands help-state quick chips to 5 destinations and unknown-command fallback to 3 allowlisted chips in [`saathi_chrome.dart`](../lib/src/features/seller/saathi_chrome.dart).
  - **Tests & device script:** Added 40 Hindi/Hinglish/English navigation cases + negative `"admin panel kholo"` refusal/audit + pending-confirmation `topicSwitch` guard in [`navigation_40_test.ts`](../supabase/functions/voice-interpret/navigation_40_test.ts), widget tests covering `"orders dikhao"`, multi-product `"Which product?"` chip disambiguation -> `"Edit product"`, `"admin panel kholo"` refusal without navigation, and `"peeche jao"` back-stack restoration in [`seller_voice_navigation_test.dart`](../test/seller_voice_navigation_test.dart), and navigation + security acceptance checks in [`SELLER_VOICE_DEVICE_SCRIPT.md`](SELLER_VOICE_DEVICE_SCRIPT.md).

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 123 files (0 changed) in 1.20 seconds.

flutter analyze --no-pub
No issues found! (ran in 5.8s)

flutter test --no-pub --reporter failures-only
+118: All tests passed!

deno test --no-check --allow-read=supabase/functions supabase/functions
110/110 intent labels · 20/20 held-out matches · 20/20 audit matches
ok | 26 passed | 0 failed (1s)

deno check supabase/functions/**/*.ts
Exit 0 (25 TypeScript files checked)
```

### Needs human

- Deploy updated `voice-interpret` Edge Function (`npx supabase functions deploy voice-interpret`) to hosted `karigar-dev`.
- Run the end-to-end phone traversal and voice navigation/admin-refusal checks in [`SELLER_VOICE_DEVICE_SCRIPT.md`](SELLER_VOICE_DEVICE_SCRIPT.md) on a physical Android device.

## Audit Prompt 3 · Verify speech-back & close remaining TTS gaps · 2026-12-01

- **Verified existing path (`file:line`):** `SellerHome._reply` (`lib/src/features/seller/seller_home.dart:1182`) -> `SellerHome._speak` (`seller_home.dart:1070`) -> `FallbackTextToSpeech.speak` (`lib/src/features/backend/voice/fallback_text_to_speech.dart:77`) -> `SarvamTextToSpeech.speak` (`lib/src/features/backend/voice/sarvam_text_to_speech.dart:24`, Edge `voice-speak` -> base64 MP3 -> `audioplayers`) with `DeviceTextToSpeech` fallback (`device_text_to_speech_native.dart` via `flutter_tts`, `device_text_to_speech_web.dart` via `window.speechSynthesis`), plus `SellerOnboarding._announce` (`lib/src/features/seller/seller_onboarding.dart:57`).
- **Gaps fixed:**
  1. **Long-reply chunking (`<= 350` chars):** Added `splitTtsChunks()` in `fallback_text_to_speech.dart` to split on sentence/word boundaries into `<= 350`-char chunks and play sequentially, stopping on cancellation.
  2. **Marathi (`mr`) device-TTS fallback:** Skipped `primary` cloud TTS for non-`en`/`hi` locales in `FallbackTextToSpeech`, mapped `mr` -> `mr-IN` in `device_text_to_speech_{native,web}.dart`, enabled `_canSpeak` / `SellerOnboarding._announce` when `ttsService.isAvailable`, and surfaced a localized missing-voice hint when system TTS lacks a locale pack.
  3. **Web autoplay & mic echo guard:** Added `TtsGestureUnlocker` (`lib/src/core/repositories/voice_service.dart:120`) to prime browser `SpeechSynthesis` on mic tap/hold (`device_text_to_speech_web.dart`), and deferred `_speak` while `_saathiState == VoiceSessionState.listening` until recording ends.
  4. **Persisted visible speaker toggle:** Added `speakRepliesPreference` (`speak_replies` in `LocalPreferencesRepository`, exposed on `MarketStore`), added a speaker `IconButton` in the Saathi panel header (`seller_home.dart:1413`), and removed the mic-hold override that forced `_speakReplies = true`.

| Scenario | Expected | Actual | Proof |
|---|---|---|---|
| Cloud TTS (`voice-speak`) throws | Fall back to device TTS | Device TTS speaks reply & shows `Play finished` | Tested (`test/saathi_spoken_reply_test.dart`) |
| Web autoplay blocked (`SpeechPlaybackBlocked`) | Show `Tap to hear`; tap retries device TTS | `Tap to hear` speaks on tap | Tested (`test/saathi_spoken_reply_test.dart`) |
| Marathi (`mr`) spoken reply | Skip `voice-speak`; use device TTS (`mr-IN`) | `voice-speak` calls = 0; device receives `mr` | Tested (`test/saathi_spoken_reply_test.dart` + code read `mr-IN`) |
| 600+ char reply | Split into `<= 350`-char sentence chunks in order | 2 chunks (`<= 350`) played sequentially | Tested (`test/saathi_spoken_reply_test.dart`) |
| Speaker toggle off + restart | Nothing plays; setting persists | `spoken` empty; `store2.speakReplies == false` | Tested (`test/saathi_spoken_reply_test.dart`) |
| Mic actively recording (`listening`) | Defer TTS until mic stops (no echo loop) | `spoken` empty during hold, plays after `Send` | Tested (`test/saathi_spoken_reply_test.dart`) |
| Phone speaker volume / `flutter_tts` audio focus / `mr-IN` pack | Audible speech on physical device | Awaits hardware verification | Needs phone |

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 123 files (0 changed) in 1.16 seconds.

flutter analyze --no-pub
No issues found! (ran in 5.7s)

flutter test --no-pub --reporter failures-only
+117: All tests passed!

deno test --no-check --allow-read=supabase/functions supabase/functions
ok | 25 passed | 0 failed (1s)

deno check supabase/functions/**/*.ts
Exit 0 (24 TypeScript files checked)
```

### Needs human

- Verify real speaker playback, `flutter_tts` fallback with `mr-IN` voice pack installed/missing, and Android media volume/focus on a physical phone (`docs/SAATHI_DEVICE_SCRIPT.md`).

## Audit Prompt 1 · Answer-to-question slot extraction (Groq strict schema + deterministic guard) · 2026-12-01

- **Root cause & reproduction:** `supabase/functions/voice-interpret/handler.ts` set `candidate = transcript` whenever answering a pending question (`response === true`), bypassing `prediction?.[field]` and saving raw filler phrases verbatim (`[createShop.name] "dukan ka naam Rajasthan Textile": expected "Rajasthan Textile", got "dukan ka naam Rajasthan Textile"`).
- **Server awareness & `createShop` slots:** Extended `pending.ts` and `handler.ts` to store and return `pendingSlot` (`shopName` for `createShop.name`, `productName` for `createProduct.name`, etc.) and `lastQuestion`, added `city` and `craft` slots to `createShop`, and forwarded `appLanguage`, `pendingSlot`, and `lastQuestion` from `VoiceCommand` / `SupabaseVoiceAssistant`.
- **Groq extraction + deterministic guard:** Added `extractSlotAnswerWithGroq` (`slot_answer_extraction` strict JSON schema `{ value, changed_slots, needs_clarification, confidence }`) in `handler.ts` and `stripAnswerFillers` / `validateSlotValue` / `hasQuestionEcho` in `supabase/functions/_shared/intents.ts` (handles length 2–60, rejects URLs/emoji/profanity placeholders/question echoes, reconciles amounts via `spokenNumbers()`, strips echoed whole-transcript responses, and logs `groq` vs `rule_fallback` to `ai_usage_events` + `extractionSource` in responses without changing SQL migrations).
- **UI localisation:** Added `craftField` across `lib/l10n/app_{en,hi,mr}.arb` (regenerated via `flutter gen-l10n`), mapped `shopName`, `city`, and `craft` in `voiceFieldLabel`, `SaathiTaskChecklistPanel`, and `seller_home.dart`.
- **Tests:** `supabase/functions/voice-interpret/slot_extraction_test.ts` verifies all 12 Prompt 1 utterances (both rule-fallback and mocked Groq), 12 new mixed Hindi/Hinglish/English utterances, and 5 deterministic guard cases (echo stripping, URL rejection, `changed_slots` correction, low-confidence clarification, and timeout `rule_fallback` usage logging). `test/conversational_loop_ui_test.dart` adds localized `createShop` checklist assertions.

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 123 files (0 changed) in 1.17 seconds.

flutter analyze --no-pub
No issues found! (ran in 5.8s)

flutter test --no-pub --reporter failures-only
+113: All tests passed!

deno test --no-check --allow-read=supabase/functions supabase/functions
ok | 25 passed | 0 failed (1s)

deno check supabase/functions/**/*.ts
Exit 0 (24 TypeScript files checked)
```

### Needs human

- Deploy updated `supabase/functions/voice-interpret` (with `_shared/intents.ts` and `_shared/pending.ts`) to hosted `karigar-dev` using `SUPABASE_ACCESS_TOKEN` in your shell.
- Run the 30-utterance live Groq extraction check + 15 held-out set against hosted `karigar-dev` and record accuracy in `docs/SAATHI_EVAL.md`.

## Audit Prompt 2 · Microphone permissions, browser prompt & error classification · 2026-12-01

- **Android & manifest audit:** Verified `RECORD_AUDIO` and `android.speech.RecognitionService` `<queries>` in `android/app/src/main/AndroidManifest.xml`, added `MODIFY_AUDIO_SETTINGS`, enforced `minSdk = maxOf(flutter.minSdkVersion, 24)` in `android/app/build.gradle.kts` (`record_android` 2.3.0 requires minSdk 24), and verified `release` buildType does not enable R8/ProGuard manifest stripping. Added `permission_handler` (`^13.0.2`) so `permanentlyDenied` and `openAppSettings()` work alongside `record`.
- **Exception classification & browser permissions:** Removed silent `catch (_)` swallowing in `recorded_speech_service.dart`, `device_speech_service.dart`, and `push_to_talk.dart`. Added `mic_permission_classifier.dart` and `browser_mic_permission{_stub,_web}.dart` to debug-log exceptions and map to `granted`, `denied`, `permanentlyDenied`, `unavailableNoHardware`, `insecureContextWeb`, `busyOtherApp`, and `unknown`.
- **Web speech & UI recovery:** Fixed `DeviceSpeechService` on web so `checkPermission()` / `requestPermission()` query `navigator.permissions` and trigger `getUserMedia({audio: true})`, and `startListening()` falls back to `hi-IN` / `en-IN` when `speech_to_text_web.locales()` returns `[]`. Updated `PushToTalkController`, `VoiceSheet`, and `Dockerfile` (`Permissions-Policy: microphone=(self)`) to show an **Open settings** button on permanent denial, HTTPS guidance on `!window.isSecureContext`, busy-mic notices, and keep typed / Wispr Flow input available.
- **Docs & tests:** Updated `docs/MOBILE_PREVIEW_QR.md` (`!window.isSecureContext` behavior) and `docs/SAATHI_DEVICE_SCRIPT.md` (5-step phone permission recovery checklist). Added unit/widget coverage in `test/web_mic_permission_test.dart`.

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 123 files (0 changed) in 1.23 seconds.

flutter analyze --no-pub
No issues found! (ran in 8.0s)

flutter test --no-pub --reporter failures-only
+111: All tests passed!

deno test --no-check --allow-read=supabase/functions supabase/functions
ok | 23 passed | 0 failed (2s)

deno check supabase/functions/**/*.ts
Exit 0 (23 TypeScript files checked)
```

### Needs human

- Run the 5-step microphone permission recovery check on an Android phone (`docs/SAATHI_DEVICE_SCRIPT.md`) and verify live browser mic capture on the HTTPS Render deployment (note: `DeviceSpeechService` requires Web Speech API support on Chrome/Edge when cloud STT is inactive).

## Audit Prompt 4 · Verify no user-visible Sarvam strings · 2026-12-01

- **Verified:** Case-insensitive scan for `sarvam` across `lib/`, `web/`, `assets/`, `android/app/src/main/res`, `docs/DEMO_SCRIPT.md`, and `README.md` found **zero user-visible strings**; only code identifiers/telemetry (`SarvamTextToSpeech`, `SpeechProviderId.sarvam`, `'sarvam_mic'`) and the server-only secret name (`SARVAM_API_KEY` in `README.md:220`) remain. Neutral labels (`Mic`, `Dictate with Wispr Flow`, `voiceProviderNotice`, `deviceSpeechNotice`) are active in `lib/l10n/app_{en,hi,mr}.arb`.

### Grep scan

```text
lib\main.dart:34: import 'src/features/backend/voice/sarvam_text_to_speech.dart';
lib\main.dart:151: primary: SarvamTextToSpeech(voiceTransport),
lib\src\core\contracts\voice_contract.dart:23: enum SpeechProviderId { device, sarvam, wispr, manual }
lib\src\features\backend\voice\recorded_speech_service.dart:16: SpeechProviderId get providerId => SpeechProviderId.sarvam;
lib\src\features\backend\voice\sarvam_text_to_speech.dart:11: class SarvamTextToSpeech implements TextToSpeechService {
lib\src\features\backend\voice\sarvam_text_to_speech.dart:12: SarvamTextToSpeech(this._transport);
lib\src\features\backend\voice\supabase_voice_assistant.dart:80: VoiceInputSource.microphone => 'sarvam_mic',
README.md:220: ... Edge Function secrets (`SARVAM_API_KEY`, `GROQ_API_KEY`, ...)
```

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 122 files (0 changed) in 1.13 seconds.

flutter analyze --no-pub
No issues found! (ran in 8.3s)

flutter test --no-pub --reporter failures-only
+107: All tests passed!

deno test --no-check --allow-read=supabase/functions supabase/functions
ok | 23 passed | 0 failed (1s)

deno check supabase/functions/**/*.ts
Exit 0 (23 TypeScript files checked)
```

### Needs human

- None for Prompt 4.

## Demo-critical Prompts C, D & F · Contextual tips, conversational step loop, and final gate · 2026-11-30

- **Prompt A, B & E status:** Verified Prompt A (spoken replies with device-TTS fallback + tap-to-hear), Prompt B (no user-visible "Sarvam" in `lib/` or `web/`), and Prompt E (`Continue in demo mode` scripted Meera flow + logo long-press reset) remain active on `main`.
- **Prompt C (Contextual tips):** Replaced the repeating 3-step `SaathiTourCard` with `SaathiTipCatalog` + `SaathiContextualTipCard` (`tip_seen_<id>` persistence, **Got it** and **Explain** buttons, completed steps never re-shown, hidden while Saathi is listening/thinking/speaking), added the `?` current-step help button on Seller Studio, and added a persisted **Hide tips** toggle in settings (defaulting `true` in demo mode). [Saathi chrome](../lib/src/features/seller/saathi_chrome.dart) · [Preferences](../lib/src/features/backend/local/local_preferences_repository.dart) · [Tips tests](../test/saathi_contextual_tips_test.dart)
- **Prompt D (Conversational agent loop & live checklist):**
  - **Edge backend:** Added `extractConversationalSlots`, `isRepeatPrompt`, `isSkipStep`, multi-slot/mid-flow correction handling (e.g. `"bhai category to textile hai"`, `"नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन"`), last-3-turn history passed to Groq when configured, and `steps`, `slots`, `changedSlots`, `correctedSlots`, `missingSlots`, `nextQuestionEn`, and `confirmationNeeded` on `voice-interpret` responses. [Shared intents](../supabase/functions/_shared/intents.ts) · [Interpret handler](../supabase/functions/voice-interpret/handler.ts) · [15-utterance Deno suite](../supabase/functions/voice-interpret/conversational_loop_test.ts)
  - **Flutter UI:** Added `VoiceTaskProgress` and persistent `SaathiTaskChecklistPanel` in Seller Studio (ticks filled slots, highlights corrected/changed steps, supports tap-to-correct on any step, and renders a localized Summary card with **Confirm and save** / **Change** across both Hold-to-Talk and scripted/live multi-turn flows). [Voice contract](../lib/src/core/contracts/voice_contract.dart) · [Seller Studio](../lib/src/features/seller/seller_home.dart) · [Loop widget tests](../test/conversational_loop_ui_test.dart)

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 118 files (0 changed) in 0.41 seconds.

flutter analyze --no-pub
No issues found! (ran in 1.6s)

flutter test --no-pub --reporter failures-only
+102: All tests passed!

deno check supabase/functions/**/*.ts
Exit 0 (all 23 TypeScript files + 8 test suites)

deno test --allow-read=supabase/functions supabase/functions
ok | 23 passed | 0 failed (632ms)
```

### Final `sarvam` UI scan (`lib/` and `web/`)

`Select-String` across `lib/` and `web/` returned only code/enum/telemetry identifiers (`SpeechProviderId.sarvam`, `SarvamTextToSpeech`, `'sarvam_mic'`) and zero user-facing UI strings.

### Needs human

- **Redeploy updated Edge Function:** `supabase/functions/voice-interpret` and `supabase/functions/_shared/intents.ts` / `pending.ts` changed in Prompt D. Run `npx supabase functions deploy voice-interpret --use-api` against the hosted Supabase project (`qbascxzkjnnkxfmksliz`) and re-run the smoke check in [Hosted apply](HOSTED_APPLY_PHASE7.md).
- **Render web deploy & phone recording:** Trigger **Manual Deploy → Deploy latest image** in Render after the GitHub Actions `ghcr.io/akshat-j1/karigar:latest` build completes, and run [DEMO_SCRIPT.md](DEMO_SCRIPT.md) on the target phone to verify real-device latency, mic audio, and TTS speaker playback.

## Demo-critical Prompt B · Voice labels · 2026-11-30

- The voice sheet now labels its paths **Mic** and **Dictate with Wispr Flow**, with Hindi and Marathi equivalents. Regenerated all three locales and updated the exact widget-test expectations. The README uses the same labels and describes synthesis and transcription generically. Its setup instructions retain the backend secret identifier.
- The initial `rg -ni sarvam lib web assets android/app/src/main/res` returned 15 matches. The seven display-copy hits were `app_en.arb:196`, `app_hi.arb:181`, `app_mr.arb:181`, `app_localizations.dart:1174`, `app_localizations_en.dart:581`, `app_localizations_hi.dart:582`, and `app_localizations_mr.dart:585`. The provider documentation comment at `voice_service.dart:72` was also neutralized. The other seven hits appear in the final scan below. The web source, assets, and Android resources had zero hits.

### Final source scan

```text
rg -ni sarvam lib web
lib\main.dart:34:import 'src/features/backend/voice/sarvam_text_to_speech.dart';
lib\main.dart:151:        primary: SarvamTextToSpeech(voiceTransport),
lib\src\features\backend\voice\recorded_speech_service.dart:16:  SpeechProviderId get providerId => SpeechProviderId.sarvam;
lib\src\core\contracts\voice_contract.dart:23:enum SpeechProviderId { device, sarvam, wispr, manual }
lib\src\features\backend\voice\sarvam_text_to_speech.dart:11:class SarvamTextToSpeech implements TextToSpeechService {
lib\src\features\backend\voice\sarvam_text_to_speech.dart:12:  SarvamTextToSpeech(this._transport);
lib\src\features\backend\voice\supabase_voice_assistant.dart:80:  VoiceInputSource.microphone => 'sarvam_mic',
```

### Gate output

```text
flutter gen-l10n
Because l10n.yaml exists, the options defined there will be used instead.

dart format --output=none --set-exit-if-changed lib test
Formatted 116 files (0 changed) in 1.06 seconds.

flutter analyze --no-pub
No issues found! (ran in 7.4s)

flutter test --no-pub --reporter failures-only
+97: All tests passed!

flutter build web --release --no-pub --no-wasm-dry-run --output .dart_tool/prompt-b-web
Compiling lib\main.dart for the Web... 122.9s
√ Built .dart_tool\prompt-b-web
```

The compiled bundle contains both new English labels. Its sole case-insensitive provider-name match was the telemetry value `sarvam_mic`. The Edge Function tree is unchanged. The conditional Deno gate did not apply.

### Needs human

- Prompt B changes display copy and requires no hosted Supabase deployment. Start Prompt C in its own session, followed by Prompt D.

## Demo-critical Prompt E · Recording demo · 2026-11-30

- **Entry and presentation.** **Continue in demo mode** creates a local Meera seller session and opens Seller Studio. The selection, app language and marketplace mode persist. The recording session hides tips and TTS diagnostics, keeps the debug banner hidden, and requests portrait on Android and iOS. Long-press the logo to confirm a reset to seeded data. [Recording setup](SETUP.md#recording-demo)
- **Script.** `assets/demo/demo_script.json` contains fourteen rows, including the automatic product summary. It uses Hindi, Hinglish and English input variants and English, Hindi and Marathi replies. Matching removes punctuation and common fillers. Draft steps accept fuzzy matches, while writes require an explicit affirmative in the current review. Saathi uses the existing TTS route after a 600–900 ms delay. [Script asset](../assets/demo/demo_script.json) · [Source script](DEMO_SCRIPT.md)
- **Data and approval.** Shop and listing writes consume a single-use local confirmation and call the existing marketplace repositories. The local Admin review session uses a separate demo admin and requires seller and product approval independently. The approved listing appears in Buyer Mode. Checkout records an order, and the order-count reply reads its items and total. The price cancellation preserves ₹250. The recording session keeps those records in memory to give each cold start and reset a fresh take.
- **Fallback.** Misses go to the existing Supabase/Groq assistant when a signed-in `demo-seller-fresh` session is already available. Otherwise they use the existing offline interpreter. Scripted confirmations are scoped to the local recording store. No Edge Function changes are needed for this local path.

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 114 files (0 changed) in 1.06 seconds.

flutter analyze --no-pub
No issues found! (ran in 6.3s)

flutter test --no-pub --reporter failures-only
+94: All tests passed!
```

The tests compare each documented reply and the automatic summary in English and Hindi. They exercise fallback on a miss, rejected and replayed confirmation, separate shop/product approval, checkout, the order total, and price cancellation. A widget test covers entry, persistence, and the logo reset. The Edge Function tree is unchanged, so the conditional Deno gate did not apply.

### Needs human

- Verify the recorded flow, portrait behavior and speaker playback on an Android phone. The existing dev project login is needed to verify hosted Groq on a miss. The recording flow uses a local marketplace. The hosted reset/seed Bash script needs a dev operator and is available from the checkout. Android and web have no hosted reset endpoint. [Hosted setup](SETUP.md#5-ai-and-voice-keys-phase-2-server-side-only)

## Demo-critical Prompt A · Saathi spoken replies · 2026-11-30

- **Root cause.** The English and Hindi entries were marked `unavailable` for TTS, so Seller Studio returned before calling speech even if the toggle was on. The toggle also defaulted off, and Demo Mode used the no-op service. On the cloud path, `voice-capabilities` converted request failures to `false`, and Seller Studio swallowed microphone cleanup and playback exceptions. The capability flags now enable English and Hindi, spoken replies start on, and Demo Mode uses device speech. [Locale flags](../lib/src/core/localization/language_capabilities.dart#L59) · [Seller Studio](../lib/src/features/seller/seller_home.dart#L687) · [Store wiring](../lib/main.dart#L74) · [Previous preflight behavior](../lib/src/features/backend/voice/supabase_voice_transport.dart#L33)
- **Trace.** Seller Studio sends its localized reply through `_reply` and `_speak` to the speech service. The connected adapter invokes `voice-speak` using the user's session. The Edge Function accepts `en` or `hi`, checks configuration and quota, maps to `en-IN` or `hi-IN`, and calls Sarvam `bulbul:v3` with `SARVAM_API_KEY`. It returns base64 MP3 as `audio/mpeg`. The adapter validates the response, decodes the bytes, and waits for `AudioPlayer` completion. Android requests transient media focus for speech. The phone's media volume and active output route still control what is audible. [Reply](../lib/src/features/seller/seller_home.dart#L792) · [Authenticated transport](../lib/src/features/backend/voice/supabase_voice_transport.dart#L10) · [Edge synthesis](../supabase/functions/voice-speak/handler.ts#L13) · [Decode and playback](../lib/src/features/backend/voice/sarvam_text_to_speech.dart#L49) · [Sarvam REST contract](https://docs.sarvam.ai/api-reference/text-to-speech/convert)
- **Failure handling.** An unavailable deployment or secret, an auth/quota/provider error, invalid MP3 data, player initialization or playback failure, or a timeout can trigger fallback. Android uses `flutter_tts` and declares visibility for the system engine. Web uses browser `SpeechSynthesis`. **Tap to hear** invokes device speech from the tap when playback requires a gesture. If device speech is unavailable, the card keeps the text and shows an audio error. Debug builds display the request, bytes when received, playback start/end, and the observed failure. [Fallback](../lib/src/features/backend/voice/fallback_text_to_speech.dart#L15) · [Android engine](../lib/src/features/backend/voice/device_text_to_speech_native.dart#L22) · [Browser playback](../lib/src/features/backend/voice/device_text_to_speech_web.dart#L15) · [Reply card](../lib/src/features/seller/seller_home.dart#L799) · [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay/)

### Gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 111 files (0 changed) in 11.30 seconds.

flutter analyze --no-pub
No issues found! (ran in 15.2s)

flutter test --no-pub --reporter failures-only
+91: All tests passed!
```

The two new widget tests cover a throwing cloud provider followed by successful device speech and blocked autoplay followed by a successful tap. The capability test now asserts English and Hindi TTS support and retains the Marathi guard. Deno checks apply when the Edge Functions change. This patch is client-only.

`flutter build apk --debug --no-pub` reported `√ Built build\app\outputs\flutter-apk\app-debug.apk`. The packaged manifest includes `TTS_SERVICE`. Flutter warned that `flutter_tts` still applies the Kotlin Gradle plugin, a compatibility issue for future Flutter versions. A fresh JavaScript debug build reported `√ Built .dart_tool\saathi-web-verify`. The final playback cleanup is present in both the APK and the fresh JavaScript bundle. The earlier WebAssembly dry run flagged three JS casts in `flutter_tts`. Karigar's web deployment uses JavaScript.

### Needs human

- Authenticate to `karigar-dev` as a demo seller and run the two-minute phone check in English and Hindi. An unauthenticated `voice-speak` POST returned `HTTP/1.1 401 Unauthorized` with `UNAUTHORIZED_NO_AUTH_HEADER`. This session has no authenticated synthesis result. If debug shows `provider_unconfigured`, verify the hosted `SARVAM_API_KEY` and `TTS_PROVIDER` configuration. If it shows 404, verify the deployed `voice-speak` function. The previous deployment and secret-name checks are recorded below. [Phone check](SETUP.md#two-minute-saathi-audio-check)
- Verify audible playback on the phone and in a fresh browser session. `adb devices -l` returned `List of devices attached` with no entries.

## Phase 7 follow-up · 2026-11-30

- **Candidate:** `5c9f1050977e0927ee9592df481e1cacae0258b6`. The five version 7 functions are live on karigar-dev and 15/15 downloaded sources match the candidate. The previous version 6 sources matched 14/14. [Rollout and rollback](HOSTED_APPLY_PHASE7.md)
- **Repairs:** The gateway handles empty success responses from minimal audit/usage inserts. Authenticated confirmation refusals are audited, including input validation, lookup, signature and downstream failures. The intent parser separates reads, navigation and writes in common mixed-language phrasing. The Groq schema constrains recognized categories, destinations, statuses and periods.
- **Draft cleanup:** The migration preserves an owner-scoped cleanup job after draft deletion. The catalog uses the Storage API, verifies completion, and retries jobs during subsequent seller catalog refreshes. Migration `20261130000400` is applied on karigar-dev. The owner removed a synthetic private object, a buyer saw no queued paths, and a fresh download and signing request both failed after cleanup. [Hosted runbook](HOSTED_APPLY_PHASE7.md)
- **Hosted evaluation:** Version 6 to version 7 moved tuning from 142/150 to 148/150 and the frozen holdout from 30/40 to 39/40. The earlier 130/150 run only saved aggregate counts. The new failure table and historical-period scoring discrepancy are documented. [Evaluation](SAATHI_EVAL.md)
- **Remaining:** Seller-dialog voice coverage and the physical phone run. The hosted evaluation and smoke tests used temporary accounts, which were removed afterward.
- **Gate output:** `Formatted 106 files (0 changed)`. Flutter analyze `No issues found! (ran in 4.4s)`. Flutter test `+89: All tests passed!`. Deno test `22 passed | 0 failed`. Deno check exit 0 for 22 TypeScript files. SQL harness `Applied 28 migrations` with PASS for `rls.sql`, `seller_tools.sql`, `social_rls.sql`, `storage_rls.sql`, `voice_actions.sql`, `voice_daily_quota.sql` and `voice_price.sql`.

## Full Phase 7 audit · 2026-11-30

- **Checkout:** `phase-7-integrate` contains the repaired main baseline followed by 7b and 7c. The audit preserved the working Seller Studio refinements found at start. See [Decisions](DECISIONS.md).
- **Repairs:** Stable seller order references, sparse product edits with a stock snapshot guard, ambiguous product navigation fallback, a shared Edge permission registry, refusal and delete auditing, and Hindi cancellation with trailing fillers. New migration `20261130000300` preserves deployed migration files. The SQL gate covers all write branches and the telemetry summary keys.
- **Local gate:** Flutter 3.50.1 and Dart 3.14.0. `Formatted 106 files (0 changed)`. Flutter analyze returned `No issues found!` and Flutter tests returned `+89: All tests passed!`. Native Deno 2.9.6 returned `20 passed | 0 failed`. `deno check` exited 0 for 21 TypeScript files. PGlite reported `Applied 27 migrations` and PASS for all seven suites. [Audit and test details](PHASE7_AUDIT.md)
- **Hosted:** At owner approval, backed up `karigar-dev`, applied `20261130000100` through `20261130000300`, and deployed all five functions from `b6dd60c`. Supabase CLI 3.4.0 verified 27 migrations, five active functions at version 6 and the three configured secret names in SETUP. Rollback source `e463514` matches 14/14 of the prior deployed TypeScript files. [Hosted evidence](HOSTED_APPLY_PHASE7.md)
- **Measured:** 20 synthetic three-stage voice turns, p50 1,574 ms and p95 2,091 ms across the complete HTTP pipeline. Mean Groq usage was 473 input and 131 output tokens. The hosted fixture score was 130/150 (86.7%), below target. All five unauthenticated calls returned 401 and the connected typed price, read, navigation and audit-isolation checks passed. The approved demo reset reached four zero counts and reseeding restored five users, two shops, four products and one order. [Evaluation](SAATHI_EVAL.md)
- **Pending:** Physical phone timing and dialog coverage. Keep the current 120-attempt daily quota, default-off auto-submit and Karigar app identity. [Saathi device script](SAATHI_DEVICE_SCRIPT.md)

## Historical Phase 7c implementation · 2026-11-30

- **State:** Phase 7c slices N1–N7 implemented on branch `phase-7c-seller-voice-nav` (branched from `phase-7b-wispr-flow` at `d151c01`), plus independent-review fixes and audit/optimistic-lock hardening. Flutter format/analyze/test gate (`+89`), local 27-migration PGlite SQL harness (7/7 suites), and Edge Function TypeScript fixture/handler checks under Node `--experimental-transform-types` passed. `deno` CLI is not installed in this Windows environment, so native `deno test` / `deno check`, hosted push of migrations `20261130000100`–`20261130000300` + updated Edge Functions, and physical device traversal in [SELLER_VOICE_DEVICE_SCRIPT.md](SELLER_VOICE_DEVICE_SCRIPT.md) remain Pending.
- **What changed:**
  - **Inventory & docs (N1, N7):** [SELLER_COMPLETENESS.md](SELLER_COMPLETENESS.md) (full seller surface/action matrix; zero remaining placeholder or dead buttons), [SELLER_VOICE_DEVICE_SCRIPT.md](SELLER_VOICE_DEVICE_SCRIPT.md) (21-step traversal script, results `Pending`), plus updates to `API_CONTRACTS.md`, `DATA_MODELS.md`, `CURRENT_STATUS.md`, and `VOICE_ARCHITECTURE.md`.
  - **Allowlisted voice navigation & deep actions (N2, N3):** New `SellerDestination` allowlist (`home`, `orders`, `orderDetail`, `products`, `productEditor`, `stock`, `earnings`, `khata`, `verification`, `shopSettings`, `photoCoach`, `help`, `language`, `back`, `close`), `SellerScreenContext`, `SellerNavigationTarget`, `SellerPromptChip`, and `SellerDestinationRegistry` in `lib/src/core/contracts/seller_destination.dart`. Server `supabase/functions/_shared/intents.ts` and `supabase/functions/voice-interpret/handler.ts` validate `navigate` strictly against the allowlist (dropping unknown/admin routes to `unknown` -> `showHelp`) and bind `transitionOrder` to owned non-terminal orders. Deterministic offline fallback in `LocalVoiceAssistant` & `SellerDestinationRegistry.resolvePhrase` supports Hindi/Hinglish/English aliases (`"आज के ऑर्डर दिखाओ"`, `"इस कटोरे की कीमत बदलो"`, `"रमेश का खाता खोलो"`, `"ऑर्डर 12 भेज दिया"`, `"वापस जाओ"`).
  - **Confirmed mutations, draft delete, & audit hardening (N3, N6):** Added `supabase/migrations/20261130000200_seller_voice_nav_and_draft_delete.sql` (`'transitionOrder'` in `pending_actions_intent_check` + `execute_voice_action` -> `public.seller_transition_order`, plus `public.seller_delete_draft_product(p_product_id)`) and `supabase/migrations/20261130000300_saathi_write_audit.sql` (service-role audit insert grants, audit logging inside `seller_delete_draft_product`, and `public.seller_voice_order_reference(p_reference)` 8-hex/UUID resolver), `auditRefusal` on refused voice/action calls, `CatalogRepository.saveSellerProduct(..., {original})` optimistic stock check + `deleteDraftProduct`, `MarketStore.updateProduct` / `deleteDraftProduct` / `updateShopDetails` / `saathiTourCompleted`.
  - **Persistent Saathi, "I'm lost" help, & completed Seller screens (N4, N5, N6):** Added `lib/src/features/seller/saathi_chrome.dart` (`SaathiPersistentDock` 48dp+ touch target + `SaathiStateBadge` on Tabs 0/1/2, `SellerBusinessPage` passing `SellerScreenContext.tools`, state propagation, and in-place vs pop navigation, plus admin-only `SellerAdminPage`, `SaathiSuggestionChips`, 3-step skippable `SaathiTourCard`, `showSaathiHelpSheet`, and plain-language `verificationExplanation`). Completed `seller_editor.dart`, `seller_business_page.dart`, `seller_home.dart`, `seller_order_dialog.dart` (copyable order reference), EN/HI/MR ARB + generated localizations.
  - **Tests & fixtures (N7):** Added `test/seller_voice_navigation_test.dart` (5 unit + widget tests) and 33 navigation/transition utterances in `supabase/functions/_shared/fixtures/saathi_utterances.json` (total 110; updated `fixtures_test.ts` + `handler_test.ts` + `actions-execute/handler_test.ts` + `supabase/tests/voice_actions.sql`).
- **Next:** Run `deno test --allow-read=supabase/functions supabase/functions` and `deno check supabase/functions/*/*.ts` in an environment with Deno installed, push `20261130000100`–`20261130000300` and redeploy Edge Functions to `karigar-dev`, and execute [SELLER_VOICE_DEVICE_SCRIPT.md](SELLER_VOICE_DEVICE_SCRIPT.md) on a physical Android phone.

### Phase 7c gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 106 files (0 changed) in 0.95 seconds.

flutter analyze --no-pub
No issues found! (ran in 4.3s)

flutter test --no-pub --reporter failures-only
+89: All tests passed!

node scripts/verify_phase7_sql.mjs (local PGlite)
Applied 27 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql

node --experimental-transform-types (fixtures_test.ts + voice-interpret/handler_test.ts + actions-execute/handler_test.ts)
110/110 intent labels
20/20 held-out matches
20/20 audit matches
13/13 Deno test functions passed
```

## Phase 7b — Wispr Flow dictation input · 2026-11-30

- **State:** Phase 7b slices 1–4 implemented on branch `phase-7b-wispr-flow` (branched from `main` at `e463514`, which holds verified Phase 7 S1–S6 and branding fixes). Flutter format/analyze/test gate and local 25-migration PGlite SQL harness passed. `deno` is not installed in this Windows environment, so `deno test` / `deno check` and hosted deploy of migration `20261130000100` + updated Edge Functions remain pending.
- **What changed:**
  - Flutter contracts, store & UI: `VoiceSessionConfig` (`autoFocusTypedInput`, `autoSubmitOnPause`, `dictationPauseDuration`), `VoiceSheetResult` (`transcript`, `source`), `VoiceSheet` (`lib/src/core/widgets/voice_sheet.dart`) with equal visible paths (`🎙 Saathi mic (Sarvam)` and `⌨️ Dictate with Wispr Flow / keyboard`), large multiline IME-friendly field (`TextInputType.multiline`, `TextInputAction.send`, `autocorrect: false`, `enableSuggestions: false`, `textCapitalization: TextCapitalization.none`, `autofillHints: null`), configurable pause auto-submit toggle, `SellerHome` + `SupabaseVoiceAssistant` forwarding `inputPath` (`sarvam_mic` | `typed_or_flow`), `reviewVoiceAction` IME-friendly transcript field, EN/HI/MR ARB + generated localizations.
  - Supabase backend: new migration `supabase/migrations/20261130000100_ai_usage_input_path.sql` (`ai_usage_events.input_path` check constraint + `ai_task_summary` `inputPath`), `provider_usage.ts`, `voice-transcribe/handler.ts`, `voice-interpret/handler.ts`, `handler_test.ts`, `supabase/tests/voice_daily_quota.sql`.
  - Docs & tests: `docs/DECISIONS.md` (D8 verified vs assumed from Wispr Flow public docs), `docs/DEMO_GUIDE.md` (Step E 20-second Flow dictation beat), `README.md`, `docs/API_CONTRACTS.md`, `docs/DATA_MODELS.md`, `docs/VOICE_ARCHITECTURE.md`, and `test/wispr_flow_voice_input_test.dart` (+ label/source updates in `test/baseline_ui_test.dart`, `test/locale_architecture_test.dart`, `test/phase_two_voice_test.dart`, `test/phase_six_s3_and_fallbacks_test.dart`).
- **Env / Supabase state:** Supabase CLI `3.4.0` installed globally and locally; `.env.dev.json` present (`karigar-dev` `qbascxzkjnnkxfmksliz`); local checkout unlinked; no secrets printed or committed.
- **Next:** Run `deno test --allow-read=supabase/functions supabase/functions` and `deno check supabase/functions/*/*.ts` in an environment with Deno, apply `20261130000100_ai_usage_input_path.sql` and redeploy `voice-transcribe` / `voice-interpret` to `karigar-dev`, and run the 20-second Wispr Flow phone beat in `docs/DEMO_GUIDE.md`.

### Phase 7b gate output

```text
dart format --output=none --set-exit-if-changed lib test
Formatted 103 files (0 changed) in 0.90 seconds.

flutter analyze --no-pub
No issues found! (ran in 4.3s)

flutter test --no-pub --reporter failures-only
+84: All tests passed!

node scripts/verify_phase7_sql.mjs (local PGlite)
Applied 25 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql
```

## Phase 7 audit · 2026-11-30

- **State:** local gate passed on `phase-7-saathi`. The independent review is recorded, and its reproducible defects are fixed. Phase 7 is deployed to `karigar-dev`. Hosted smoke checks and the Android run are pending. [Audit evidence](PHASE7_AUDIT.md)
- **App identity:** The displayed name is Karigar. The Android application ID is `com.karigar.teammate`.
- **Changed (`32b7b3b`, `b69d4f4`):** resolved committed markers, regenerated EN/HI/MR, restored refresh and accessibility, and added S4c, the signed pre-verification rename, SQL-backed answers, server refusals and provider usage/quota. The independent review also fixed price intent precedence, monthly read routing and khata settlement dates. Migration versions are 24 unique and ordered.
- **Hosted apply:** On 2026-11-30, the owner backed up the database, applied migrations `20261129000100` through `20261129000400`, and deployed all five voice Edge Functions to `karigar-dev` (`qbascxzkjnnkxfmksliz`). The Supabase CLI reported success for both operations. [Hosted runbook](HOSTED_APPLY_PHASE7.md)
- **Next:** Complete the hosted smoke checks and Android run. Record the deployed function versions and confirm the old release SHA against the deployment record. The Phase 6 backend is the documented rollback candidate.

### Audit gate output

```text
flutter pub get --offline
Got dependencies!

flutter gen-l10n
Because l10n.yaml exists, the options defined there will be used instead.

dart format --output=none --set-exit-if-changed lib test
Formatted 102 files (0 changed) in 0.23 seconds.

flutter analyze --no-pub
No issues found! (ran in 2.1s)

flutter test --no-pub --reporter failures-only
+80: All tests passed!

deno test --allow-read=supabase/functions supabase/functions
77/77 intent labels
20/20 held-out matches
ok | 17 passed | 0 failed (1s)

deno check supabase/functions/*/*.ts
All 21 TypeScript files checked successfully.

KARIGAR_PGLITE_MODULE=/tmp/karigar-phase7-sql/node_modules/@electric-sql/pglite/dist/index.js node scripts/verify_phase7_sql.mjs
Applied 24 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql

rg -n --hidden -g '!.git/**' -g '!build/**' -g '!node_modules/**' -g '!.dart_tool/**' '^(<{7}|={7}$|>{7})' .
No output (exit 1).
```

Both connected-config client builds succeeded. A credential-pattern scan of tracked source and the web and debug APK artifacts found zero server-key candidates and zero bundled `.env` files. Both builds contained the expected Supabase URL and public key. Bash/Python dry-run checks passed against a CLI mock. PowerShell runtime remains unverified.

Independent review reproduced the initial gate on `32b7b3b` and found three blockers. Commit `b69d4f4` fixes all three and includes a new localized quota widget test. [Review record](PHASE7_AUDIT.md#independent-review)

The older reports below are preserved as historical claims. The audit found no `20261129000100_voice_price_actions.sql` in the export. The repaired version is `20261129000200_voice_price_actions.sql`.

## Historical Phase 7 export claims

- **Resume point:** Continue from S1/S2/S3. The export is missing the later Codex files described in the session summary, so verify against source and test rather than assuming those slices are on disk.
- **Plan:** add a 70-utterance deterministic fixture/eval, add cancel handling for `रहने दो` and conversation task state, add owner-scoped SQL read RPCs and matching intents, then add audit/usage registry coverage.
- **Assumptions:** hosted Supabase and physical device remain unverified; only Deno, SQL harness, and Flutter work can be completed from this environment.
- **Next gate:** run the smallest Deno/SQL checks before broader Flutter validation.
- **What changed 2026-11-30:** added 77-item utterance fixture and eval, cancellation handling for `रहने दो`/cancel, monthly-sales UI reply, and owner-scoped SQL read RPCs plus audit/usage tables.
- **Verified:** Flutter analysis `No issues found`; Flutter tests `79/79 passed`; Deno fixture/voice batch `5 passed, 0 failed`; local PGlite migrations and all SQL suites passed.
- **Pending:** hosted deployment/credentials, live Groq/Sarvam calls, full action registry, provider usage writes, remaining write journeys, device script and device verification.

### Historical Slice 0 report

Phase 6.5 merged into `main` at `ea59155`. Branch `phase-7-saathi` started from that merge. The task prompt puts Slice 0 ahead of the feature slices.

- **Before:** Flutter 3.50.1 reported 67 passed, 12 failed at the Phase 7 branch point. Pre-merge `main` at `e47d865` reported 65 passed, 14 failed. It reproduced all 12 and also failed two S3 cases fixed in Phase 6.5.
- **Root causes:** Buyer tests reached into a lazily built horizontal filter row, several tests targeted controls or copy changed by the UI redesign, and seller voice exposes two valid microphone controls. The real app defects were a Refresh button that showed a message and fixed-height buyer category and seller product cards that overflowed at large text sizes. Slice 0 fixes those app defects and preserves the original test coverage.
- **After:** `dart format --output=none --set-exit-if-changed lib test` reported `Formatted 102 files (0 changed) in 0.87 seconds.` `flutter analyze --no-pub` reported `No issues found! (ran in 5.0s)`. `flutter test --no-pub --reporter failures-only` reported `+79: All tests passed!`. No tests were skipped or deleted.
- **Needs human gate run:** Hosted Supabase CLI status and physical Android interaction remain pending. `adb devices -l` showed no connected device. Direct Supabase Auth health previously returned HTTP 200.

### Historical S4c report

- Existing `voice-interpret` and `actions-execute` now stage and confirm price edits for a uniquely named listing owned by the seller. Missing or overlapping titles prompt clarification. Hindi, Hinglish, English, and editable typed fields use the same signed review. An edited price supersedes the prior proposal.
- Migration `20261129000100_voice_price_actions.sql` checks product ownership and the ₹1–₹10,000,000 bounds inside SQL. The write preserves stock and approval state and records a confirmation in the owner-readable `saathi_audit_log`. Hosted deployment and live voice are pending.
- `deno test --no-check supabase/functions` reported `ok | 9 passed | 0 failed`. `deno check` passed for all 19 Edge TypeScript files. The local PostgreSQL harness applied 21 migrations and passed all six SQL suites including `voice_price.sql`.
- **Next:** S1 gap spec and 60-item utterance evaluation. The broader S4 fuzzy matching flow and S5 registry remain planned.

## Phase 6.5 — 2026-11-29

**Release verification remains open.** [Feature audit](FEATURE_AUDIT.md), [Android run sheet](DEVICE_RUN_SHEET.md), and [roadmap](ROADMAP.md) are complete. Device results remain **Pending** in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md).

- **Works locally.** Eight Deno mocks passed. All 20 migrations applied and all five SQL suites passed in an in-memory PostgreSQL harness with stub Supabase auth/storage schemas. The Deno Hindi probe classified `आज कितने ऑर्डर आए?` as `todayOrders`.
- **Partial.** Source and local tests cover staged shop/listing writes, independent approvals, catalog visibility, and simulated checkout. The order-count reply now reads orders for the signed-in seller's shop directly. It shows a retry if that read fails. The S3 Flutter regression checks a fresh count during a catalog outage and a retry on an order-read outage. The full Flutter rerun completed with the baseline failures listed below.
- **Missing and parked.** Existing listing price edits and general shop edits have no usable path. The price intent produces guidance without staging a write. Business Q&A handles a fixed set of intents. Sales are simulated order totals and khata tracks paid/owed entries. Dedicated received/outstanding totals, profit reporting, and AI token/latency telemetry are absent.
- **Blocked.** Hosted link, secret/deployment state, function invocation, remote SQL, Chrome, and physical hardware. The initial Flutter attempt stopped at SDK cache permissions. The rerun passed analysis and executed the suite.

### Latest Flutter gate

The Phase 6.5 checkout removes the unused localization import from `lib/src/features/buyer/buyer_home.dart`. The teammate export still calls `categoryLabel` and retains the import.

~~~text
dart format --output=none --set-exit-if-changed lib test
Formatted 102 files (0 changed) in 0.88 seconds.

flutter analyze
No issues found! (ran in 5.0s)

flutter test --reporter expanded
00:29 +67 -12: Some tests failed.
~~~

First failing test: `buyer search, category filter, and saved items persist`. The call to `find.text('All crafts')` at `test/baseline_ui_test.dart:116` finds no widget. `WidgetController.ensureVisible` throws `Bad state: No element` via `_tap` at line 75. The isolated test reproduced the same failure on formatting-only commit `edbdb69`, which retains the import. Release handoff: 12 pre-existing baseline test failures, under triage. Merge approved with this recorded exception. Phase 7 starts with a 30-minute Flutter triage slice.

### Previous gate and hosted status

- Baseline formatting commit `edbdb69` (`chore: format baseline`) contains only the four files flagged on `main`. GitHub branch `phase-6.5-verify` points to this commit. The Phase 6.5 changes remain uncommitted in the isolated checkout. GitHub `main` is still `e47d865`.
- With network and SDK cache access, `flutter pub get` succeeded and the format check reported `Formatted 102 files (0 changed) in 0.90 seconds.` The gate stopped at the first analyzer failure. Flutter tests were skipped.

~~~text
warning - Unused import: '../../core/localization/localized_labels.dart'. Try removing the import directive - lib\src\features\buyer\buyer_home.dart:6:8 - unused_import
1 issue found. (ran in 5.8s)
~~~

- The read-only `scripts/demo_karigar_dev.sh status` stopped because the checkout is unlinked. The link attempt requires a Supabase CLI access token. A direct Supabase Auth health request with the local public client config returned HTTP 200. Fixture counts, authenticated Edge calls, and device testing remain pending.
- The Phase 7 prompt contains the server-first fallback and S4c priority. Start Codex from the teammate workspace with `codex --profile karigar-phase7` to select the local workspace-write profile. Its Flutter entry point is `& "$env:FLUTTER_ROOT/bin/flutter.bat"`. The SDK cache write probe and Flutter 3.50.1 startup passed in the current workspace. The profile requests network access, but both Windows sandbox probes failed to connect, so retain the fallback in the prompt.

### Earlier gate output

Flutter SDK cache reports stable **3.50.1** with **Dart 3.14.0**. The commands used the installed Dart executable and Flutter tool snapshot directly after the Windows launchers hit SDK cache access. The isolated Git checkout and the teammate export differ in their UI source.

**`dart format --output=none --set-exit-if-changed lib test`** on `phase-6.5-verify` (exit 1). Untouched `main` at `e47d865` reported the same four files.

```text
Changed lib\src\core\theme\design.dart
Changed lib\src\features\buyer\buyer_home.dart
Changed lib\src\features\buyer\product_tile.dart
Changed lib\src\features\seller\seller_home.dart
Formatted 102 files (4 changed) in 2.28 seconds.
```

The teammate export returned exit 0 with `Formatted 102 files (0 changed) in 0.77 seconds.` Both invocations warned `Failed to resolve package URI "package:flutter_lints/flutter.yaml"`. The existing `main` formatting drift is still present.

```text
flutter analyze
Flutter failed to write to a file at "C:\Users\agnih\Desktop\flutter\bin\cache\libimobiledevice.stamp". The flutter tool cannot access the file or directory.
Please ensure that the SDK and/or project is installed in a location that has read/write permissions for the current user.
exit 1
flutter test
Flutter failed to write to a file at "C:\Users\agnih\Desktop\flutter\bin\cache\libimobiledevice.stamp". The flutter tool cannot access the file or directory.
Please ensure that the SDK and/or project is installed in a location that has read/write permissions for the current user.
exit 1
```

`dart pub get --offline` could not find `http` in the accessible cache. Online fallback returned `Got socket error trying to find package http at https://pub.dev.`

**`deno test --no-check supabase/functions`** on `phase-6.5-verify` (exit 0).

```text
deno 2.9.6 (stable, release, x86_64-pc-windows-msvc)
running 1 test from ./supabase/functions/_shared/guard_test.ts
auth precedes rate limiting and oversize bodies never reach a vendor ... ok (80ms)
running 3 tests from ./supabase/functions/voice-interpret/handler_test.ts
transcript fixtures preserve Hindi, Hinglish and English amounts ... ok (9ms)
fallback fills slots, supersedes a correction and executes only the revised action ... ok (64ms)
Groq uses strict structured output but mismatched amounts still require clarification ... ok (3ms)
running 1 test from ./supabase/functions/voice-interpret/seller_tools_test.ts
Hinglish stock and khata amounts become signed proposals, never direct writes ... ok (54ms)
running 1 test from ./supabase/functions/voice-speak/handler_test.ts
spoken replies use the optional Hindi Bulbul MP3 contract ... ok (46ms)
running 2 tests from ./supabase/functions/voice-transcribe/handler_test.ts
uses Saaras codemix with a bounded WAV upload ... ok (45ms)
maps upstream limits without forwarding response content ... ok (1ms)

ok | 8 passed | 0 failed (796ms)
```

`deno check` passed for all 16 Edge TypeScript files in the export. Local SQL output on the branch:

```text
Applied 20261128002000_profile_language_marathi.sql
rls.sql assertions passed
seller_tools.sql assertions passed
social_rls.sql assertions passed
storage_rls.sql assertions passed
voice_actions.sql assertions passed
```

### Hosted backend and Chrome smoke

| Check | Result |
| --- | --- |
| Client config | `.env.dev.json` present in the export with `SUPABASE_URL` and `SUPABASE_ANON_KEY`. Host matched `karigar-dev` (`qbascxzkjnnkxfmksliz`). |
| `supabase link` / management | Needs human. No linked project metadata in this checkout. `supabase` returned `CommandNotFoundException`; the npm fetch returned `EACCES`. |
| Secret names | Needs human. Verify `SARVAM_API_KEY`, `GROQ_API_KEY`, and `ACTION_HMAC_SECRET` with `supabase secrets list`. Their hosted state is unknown. |
| Five deployments and authenticated calls | Needs human. Deployment status and live responses for `voice-capabilities`, `voice-transcribe`, `voice-interpret`, `actions-execute`, and `voice-speak` are unknown. |
| Unauthenticated `voice-capabilities` | Needs human. PowerShell POST with no headers and with anon API key only both returned `Unable to connect to the remote server`. A third probe returned `curl: (7) Failed to connect to qbascxzkjnnkxfmksliz.supabase.co:443 after 119 ms: Could not connect to server` and `voice-capabilities HTTP 000`. No refusal or success status was observed. |
| Hosted SQL | Needs human. All five suites ran locally. Run the same suites on linked dev with a database login and capture the results. |
| Chrome | Needs human. `bash -n scripts/demo_karigar_dev.sh` passed. Reset and seed were skipped because hosted access and demo credentials were unavailable. Both connected smoke and local demo launch were blocked before UI startup. Keyless `flutter build web` hit the same SDK stamp error. |

**Smoke deviations found by inspection.** The guide previously checked out seeded products and allowed the final order query against a different shop. It now uses the fresh seller's exact listing and expects one order for that seller. The two-shop checkout remains optional. No browser step was observed in this phase.

### Triage

| Priority | Item | Disposition |
| --- | --- | --- |
| Blocker | Connected `todayOrders` could return an old or zero count after a swallowed refresh failure. | Source fix and S3 regression in `market_store.dart`, `seller_home.dart`, and `phase_six_s3_and_fallbacks_test.dart`. Run the regression with Flutter before ship. |
| Blocker | Current Flutter gate, hosted smoke, live Hindi voice and device install pending. | Needs human. See below. |
| Should | Existing-item price edit, general shop edit, richer business questions, and provider telemetry. | Parked for later phases. |
| Should | High-volume order count uses the existing orders list read. | Parked exact server-side counting beyond the API row window. Fresh demo fixtures are small. |
| Nit | Prior guide mixed the spine with multi-shop checkout. | Guide corrected. |

### Needs human

1. Carry the 12 pre-existing baseline test failures into Phase 7 Slice 0. Compare the failure lists on main and the Phase 6.5 checkout, fix what can be reproduced, and record the before/after counts.
2. Log in to Supabase CLI with project access (`SUPABASE_ACCESS_TOKEN` for noninteractive use, `SUPABASE_DB_PASSWORD` if prompted). Link `karigar-dev`, list secret names and deployments, and run the five SQL suites. For script seeding and sign-in use `KARIGAR_DEMO_PASSWORD`. Keep values in the local environment or the service dashboard. For this checkout, copy only the existing public `.env.dev.json` client config locally.
3. Run the scoped demo reset and seed on linked `karigar-dev`. Run the Chrome guide and record both authenticated and unauthenticated capability responses. Run the [Android checklist](DEVICE_RUN_SHEET.md) and record actual observations, including live Hindi STT/TTS and camera results.

**Branch and slices.** The teammate export has no Git metadata. The changes also live on local branch `phase-6.5-verify` in `%TEMP%\karigar-phase65-ee3c8ae426e643f7a6db45a12c0dca0c`, based on the locally cached `origin/main` at `e47d865`. Fetching GitHub failed at connection. The branch retains its existing UI. Gate-dependent commits and the fresh phase review remain pending.

**Phase 6 history follows.** Outputs and checkout claims in the original handoff below belong to the earlier run.

Primary entry point for taking over **Karigar** on physical Android devices and finishing Phase 6 M5. Keep facts accurate; never invent hardware test passes.

- **Detailed history since `75bde12`:** [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md)
- **Step-by-step phone testing instructions:** [ANDROID_DEVICE_TESTING.md](ANDROID_DEVICE_TESTING.md)
- **Hardware results checklist (currently Pending):** [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md)

---

## 1. Snapshot

- **What is Karigar:** A bilingual voice-first social commerce Flutter app (`com.karigar.teammate`) combining a Pinterest-inspired **Buyer Mode** feed (crafts, carousels, storefronts, stories, follows, multi-shop cart, simulated checkout, receipts) with a Hindi/Hinglish/English **Seller Studio** (voice-assisted shop/listing creation, private draft photos, inventory, orders, earnings, khata, and in-app admin moderation queues).
- **Date:** 2026-11-28
- **GitHub state:** **PR #4** merged cleanly into `main` at merge commit **`cd5fed8`** (preserving all 5 Phase 6 M1–M4 commits ending at `7fed9f3`). Currently checked out on fresh branch **`phase-6-device-testing`** created from updated `main`.
- **Development database:** **`karigar-dev`** (`qbascxzkjnnkxfmksliz`, Mumbai `ap-south-1`), configured locally in gitignored `.env.dev.json`.
- **Latest automated & Web gates (verified at `cd5fed8`):**
  - `dart format --output=none --set-exit-if-changed lib test`: `102` files, `0` changes
  - `flutter analyze`: `0` issues
  - `flutter test`: **79/79 passed** (including full S3 Hindi journey, error fallbacks, ARB parity, Marathi capability gating, accessibility `2.0x` scaling, and performance benchmarks)
  - Edge Functions: `deno test --no-check supabase/functions` (**8/8 passed**) & `deno check supabase/functions/*/*.ts` (`0` errors)
  - Remote SQL RLS suites on `karigar-dev`: `rls.sql`, `storage_rls.sql`, `seller_tools.sql`, `voice_actions.sql`, `social_rls.sql` (**5/5 passed**)
  - Builds: `flutter build web --dart-define-from-file=.env.dev.json` (`build/web`) and `flutter build apk --debug --dart-define-from-file=.env.dev.json` (`build/app/outputs/flutter-apk/app-debug.apk`) succeeded; `./gradlew assembleRelease` fails explicitly unless gitignored `android/key.properties` exists
  - Consolidated Chrome E2E on `http://127.0.0.1:4173`: passed Demo fallback, Hindi Seller S3 clarify/confirm & pending isolation, independent Admin approvals, multi-shop Buyer Cart & Demo checkout, Seller `"आज कितने ऑर्डर आए?"`, and Marathi disabled-mic typed fallback (`0` leftover `@demo.karigar.example.com` rows after reset)

---

## 2. What Works vs. Real AI/Backend vs. Simulated

| Layer | Real Hosted Services (`karigar-dev`) | Simulated / Local / Beta |
| --- | --- | --- |
| **Auth & Profiles** | Supabase Email/Password Auth + `public.profiles` (`is_admin`, `preferred_language` `en`/`hi`/`mr`) | Offline **Demo Mode** uses ephemeral local profiles (`LocalAuthRepository`) |
| **Catalog, Cart, Orders, Social** | `public_catalog` & `public_social_posts` views (`security_invoker = true`), `place_order`, `replace_cart`, `follows`, `shop_follower_counts`, private `product-media` Storage + signed URLs | Checkout **simulates payment** (`"Demo checkout — no real payment collected"`); Demo Mode runs offline seed data labeled `Demo data` |
| **Voice & AI (`voice-*` + `actions-execute`)** | `voice-transcribe` -> **Sarvam `saaras:v4`**, `voice-interpret` -> **Groq `openai/gpt-oss-120b`**, `actions-execute` -> HMAC-SHA256 `execute_voice_action`, `voice-speak` -> **Sarvam `bulbul:v3`** (Edge Function tested; handset playback pending) | `LocalVoiceAssistant` uses deterministic local matching in Demo Mode; `WisprSpeechServiceStub` inert; `Simple Mode` + typed sheet handle provider/mic failures; **Marathi (`mr`) is Beta UI only** with mic/TTS disabled |
| **Moderation & Seller Tools** | Independent `admin_review_seller` / `admin_review_product` RPCs (`moderation_events`), `seller_transition_order` (restores stock on cancel), `seller_set_stock`, `khata_entries` | Seller KYC collects craft/city metadata only (no Aadhaar/PAN); Khata balances & earnings are demo-oriented bookkeeping |

---

## 3. Where Core Screens & Services Live

- **App entrypoint & central state:** [lib/main.dart](../lib/main.dart), [lib/src/core/market_store.dart](../lib/src/core/market_store.dart), [lib/src/core/config/app_config.dart](../lib/src/core/config/app_config.dart)
- **Buyer Mode UI:**
  - Discovery & navigation: [lib/src/features/buyer/buyer_home.dart](../lib/src/features/buyer/buyer_home.dart), [product_tile.dart](../lib/src/features/buyer/product_tile.dart), [story_card.dart](../lib/src/features/buyer/story_card.dart)
  - Product & storefront: [product_detail_page.dart](../lib/src/features/buyer/product_detail_page.dart), [artisan_shop_page.dart](../lib/src/features/buyer/artisan_shop_page.dart)
  - Cart & receipts: [cart_page.dart](../lib/src/features/buyer/cart_page.dart), [order_receipt_dialog.dart](../lib/src/features/buyer/order_receipt_dialog.dart)
- **Seller Studio & Admin UI:**
  - Studio home & onboarding: [seller_home.dart](../lib/src/features/seller/seller_home.dart), [seller_onboarding.dart](../lib/src/features/seller/seller_onboarding.dart), [seller_editor.dart](../lib/src/features/seller/seller_editor.dart), [seller_voice_confirmation.dart](../lib/src/features/seller/seller_voice_confirmation.dart)
  - Business tools & Admin queue: [seller_business_page.dart](../lib/src/features/seller/seller_business_page.dart), [seller_admin_page.dart](../lib/src/features/seller/seller_admin_page.dart), [seller_order_dialog.dart](../lib/src/features/seller/seller_order_dialog.dart), [seller_photo_dialog.dart](../lib/src/features/seller/seller_photo_dialog.dart)
- **Auth & Shared Voice Widget:** [email_auth_page.dart](../lib/src/features/auth/email_auth_page.dart), [voice_sheet.dart](../lib/src/core/widgets/voice_sheet.dart)
- **Backend Adapters & Localization:**
  - Supabase adapters: `lib/src/features/backend/supabase/` (`supabase_*_repository.dart`, `product_media_upload.dart`)
  - Voice & TTS adapters: `lib/src/features/backend/voice/` (`device_speech_service.dart`, `recorded_speech_service.dart`, `supabase_voice_assistant.dart`, `sarvam_text_to_speech.dart`)
  - Localizations & capabilities: `lib/l10n/app_{en,hi,mr}.arb`, [language_capabilities.dart](../lib/src/core/localization/language_capabilities.dart), [localized_labels.dart](../lib/src/core/localization/localized_labels.dart)
- **Supabase & Tooling:** `supabase/migrations/` (`20` migrations), `supabase/functions/` (`5` Edge Functions), `supabase/tests/` (`5` SQL suites), `scripts/demo_karigar_dev.sh`

---

## 4. Quick Start for the Next Developer

Full machine prerequisites and environment separation live in [SETUP.md](SETUP.md); beginner USB phone instructions live in [ANDROID_DEVICE_TESTING.md](ANDROID_DEVICE_TESTING.md).

```sh
# 1. Confirm gitignored dev config points to karigar-dev (do NOT commit .env.dev.json)
git check-ignore .env.dev.json

# 2. Seed repeatable @demo.karigar.example.com test accounts & shops (optional for connected QA)
./scripts/demo_karigar_dev.sh seed

# 3. Install & run debug build on a connected Android phone
flutter run --dart-define-from-file=.env.dev.json

# 4. Run offline demo mode without any backend config
flutter run
```

When finished demonstrating or testing, clean synthetic demo rows with `./scripts/demo_karigar_dev.sh reset`. See [DEMO_GUIDE.md](DEMO_GUIDE.md) for the exact S3 demo script and [SECURITY.md](SECURITY.md) for audit details.

---

## 5. Remaining Tasks Before Public Release

1. **Physical Android Verification (M5 — Current Next Step):** Execute all 10 hardware checks on real Android phone(s) following [ANDROID_DEVICE_TESTING.md](ANDROID_DEVICE_TESTING.md) and record honest pass/fail notes in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md):
   - Clean APK install & cold start (`com.karigar.teammate`), microphone runtime permission & Settings recovery, Hindi/Hinglish offline Google Speech packs (`DeviceSpeechService`), live Sarvam STT WAV upload & TTS playback + echo timing, multi-turn voice clarify/correct, real camera capture & `<= 512 KiB` private photo upload, end-to-end S3 journey, TalkBack + `1.3x`–`2.0x` OS font scaling + profile-mode memory/jank, offline/Airplane Mode recovery, and screen-recorded demo video.
2. **Pre-Production Hardening (Out of Scope for Dev Branch):**
   - Have a native Marathi speaker review `lib/l10n/app_mr.arb`.
   - Provision a separate **production Supabase project** (never `karigar-dev`) with email confirmation enabled, separate API keys/HMAC secret, and `.env.prod.json`.
   - Generate and back up a permanent **release upload keystore** referenced by gitignored `android/key.properties` ([SETUP.md §7](SETUP.md#L147)), and integrate real payment/kyc compliance if moving beyond hackathon demo checkout.

---

## 6. Historical Phase Ledger

- **Phases 0–3:** Offline baseline, Supabase schema/RLS/order/storage architecture, voice Edge Functions & HMAC actions, seller verification/inventory/orders/earnings/khata. Verified offline at handoff `75bde12`.
- **Phases 4–6 (`5d8dee8`, `5301488`, `cd5fed8`):** Live `karigar-dev` + Sarvam + Groq bring-up, Buyer Cart/Checkout/ProductDetail/Storefront/Social Stories (`PR #2`), EN/HI/MR localization + a11y + performance (`PR #3`), S3 fallback suite + security/artifact audit + repeatable demo scripts + Android release signing prep (`PR #4`). Details in [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) and [CURRENT_STATUS.md](CURRENT_STATUS.md).

## Session log

- **2026-11-30 · Full Phase 7 audit** — Verified the integrated Flutter, native Deno and SQL gates. Applied the three approved migrations to karigar-dev and verified version 6 of all five functions with synthetic fixtures. Physical Android run remains pending.

- **2026-11-30 · Phase 7 S1/S2/S3 continuation** — Added a 77-item Saathi deterministic fixture/eval, monthly-sales and cancellation handling, owner-scoped SQL read RPCs for orders/sales/money/low-stock/top-products, and audit/usage schema foundations. Verified Flutter analysis, 79/79 Flutter tests, 5/5 focused Deno tests, and all local PGlite migrations/SQL suites. Hosted and device checks remain Pending.

- **2026-11-29 · Phase 6.5** — Captured gates, ran Edge mocks and local SQL, audited capabilities, fixed stale voice order count, corrected the Chrome guide, and added the Android run sheet and roadmap prompts. Flutter, hosted spine, and hardware verification remain open.
- **2026-11-29 · Phase 7 readiness** — Phase 6.5 is still open. Retried Flutter analysis and received the same SDK cache write error at `libimobiledevice.stamp`. The hosted capability POST again returned curl error 7 and HTTP 000. The checkout has no Supabase CLI on PATH or Supabase management credentials in the environment. Device results are Pending. Phase 7 remains at the precondition.

For Phase 7 preparation, checked the current provider contracts. Groq Chat Completions supports strict JSON schemas for `openai/gpt-oss-120b` (131,072 context tokens and 65,536 maximum output tokens). Strict schema mode excludes streaming and provider tool calls, so dispatch typed tool choices in the Edge Function. Sarvam documents `saaras:v4` with `codemix` at `POST /speech-to-text` for clips under 30 seconds and `bulbul:v3` at `POST /text-to-speech` with MP3 support and a 2,500-character REST limit. The current 25-second recording and 400-character TTS limits fit those contracts. [Groq model](https://console.groq.com/docs/model/openai/gpt-oss-120b) · [Groq structured output](https://console.groq.com/docs/structured-outputs) · [Sarvam STT](https://docs.sarvam.ai/api/api-guides-tutorials/speech-to-text/overview) · [Sarvam TTS](https://docs.sarvam.ai/api/api-guides-tutorials/text-to-speech/bulbul-v3-best-practices)
- **2026-11-29 · Phase 6.5 gate rerun** — Published the separate formatting baseline. Format passed, analysis stopped at an unused buyer import, and authenticated CLI status requires a Supabase access token. Added the requested Phase 7 startup note.
- **Phase 6.5 import fix** — Removed the unused import on the Git branch. Format and analysis passed. The full Flutter run finished with 67 passing and 12 failing tests. First failure was the missing buyer filter widget at `test/baseline_ui_test.dart:116`. Phase 7 has not started.
- **Phase 6.5 release decision** — Approved commit and merge with 12 pre-existing baseline test failures, under triage. Phase 7 starts with Slice 0 before the feature work.
- **Phase 7 Slice 0** — Verified that all 12 failures predated Phase 6.5, repaired the affected journeys and layout, and brought the gate to 79/79.
- **Phase 7 S4c** — Verified signed price proposals and Hindi, Hinglish, English, and typed corrections with Deno. Local PostgreSQL checked seller ownership, bounds, cancellation, replay resistance, and audit visibility. Hosted and device verification remain pending.

- **2026-11-30 · Phase 7 audit** — Repaired the committed export and restored local gate coverage.
- **2026-11-30 · Hosted Phase 7 rollout** — The owner completed both backups, applied the four migrations, and deployed all five Edge Functions. Hosted smoke checks and Android testing remain pending.

- **2026-11-30 · Demo-critical Prompt A** — Enabled English and Hindi Saathi playback and added Android and web fallback, a tap-to-play action, debug diagnostics, and widget regressions. Authenticated cloud playback and the phone speaker check remain pending.

- **2026-11-30 · Demo-critical Prompt E** — Added Meera’s recording session, the localized Saathi script, independent local reviews, and a logo reset. Phone recording and hosted Groq on an unmatched line remain pending.

- **2026-11-30 · Demo-critical Prompt B** — Updated voice-path labels in English, Hindi and Marathi and removed speech-provider branding from README copy.
