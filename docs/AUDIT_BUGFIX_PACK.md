# Voice bug-fix pack audit · 2026-12-01

**Recording verdict: no-go for an authenticated phone recording.** The local scripted rehearsal passes. Hosted rollout and physical audio checks remain open. See the [raw gate output](#raw-gate-output) and [scripted rehearsal](#scripted-rehearsal).

| Gate | Before | After |
| --- | --- | --- |
| Dart format | 123 files, zero changes | 123 files, zero changes |
| Flutter analyze | No issues | No issues |
| Flutter tests | 121 passed | 129 passed |
| Deno tests | 26 passed | 33 passed |
| Deno check | 25 TypeScript files | 25 TypeScript files, exit 0 |
| Local SQL | 28 migrations, seven suites passed | 29 migrations, seven suites passed |

Audit range starts at `01ab0b2` and ends at initial `54976af`. The audit began from a clean local `main` with nine pack commits ahead of the tracking reference and two upstream commits outside the audit range. The referenced `prompts/12-BUGFIX-voice-prompts.md` was absent from the checkout and supplied attachments. I used the audit prompt, the twelve cases already in `slot_extraction_test.ts`, and the surviving bug-hunt and demo documents.

| Prompt | Verdict | Evidence |
| --- | --- | --- |
| 1. Slots | Partial | Prompt 1 cases pass in rules and mocked Groq. Corrected cross-slot placement, question echoes, name replacement, unsupported amounts and lost shop metadata. Two independent rule-only phrases retain their introductory words. |
| 2. Microphone | Partial | Existing permission-state, settings, device callback, and chunked dictation tests pass. Backgrounding a hold now cancels it. Fresh APK and physical mic verification remain open. |
| 3. Speech back | Partial | Widget and unit tests cover provider failure, Marathi, chunk order, quota, empty MP3, 401, 503, persisted preference, and browser tap-to-play. Physical output and a system voice-settings action remain open. |
| 4. Branding | Done | The source scan found only the seven backend references and the README's secret identifier. EN, HI, and MR ARB/generated labels, web metadata, tour content, assets, and Android resources contain no branded display text. |
| 5. Navigation | Partial | Established 40/40, independent 20/20 after repairs. Invalid model routes and seller admin requests are refused and audited. The matrix identifies touch-only utilities and device checks. |
| 6. Safety and bug hunt | Partial | Eight registered mutations × five invalid-confirmation scenarios were tested at the Edge boundary. SQL exercises ownership, existing write branches, replay, moderation, and quotas. End-to-end hosted and outage checks remain open. |

## Accuracy

| Corpus | Baseline | After repairs |
| --- | --- | --- |
| Existing deterministic intent fixtures | 110/110 main, 20/20 held-out, 20/20 prior audit | Same |
| Prompt 1 slot table | 12/12 rules; 12/12 with mocked Groq | Same |
| Independent slot corpus | 21/25 rules; 24/25 with mocked Groq | 23/25 rules; 25/25 with mocked Groq |
| Navigation | 40/40 established; 15/20 independent | 40/40 established; 20/20 independent |

The initial scores are the out-of-sample measurements. The 25 cases were frozen before fixes. The numeric changes addressed unsupported Hindi number words and amount validation across all fields. The two remaining rule misses are `we're based in Pune` and `arrey item is Painted Mango Box`; the mock proves data handling with an expected model result and does not measure hosted model accuracy.

## Findings

| ID | Part | File and evidence | Severity | Status |
| --- | --- | --- | --- | --- |
| A01 | 1 / 6 | `20261130000200_seller_voice_nav_and_draft_delete.sql:25`; SQL regression failed with `Confirmed shop lost its city or craft`. | Blocker | Fixed in `804dadb`. The signed payload carries the canonical craft, while review keeps the spoken label. The new SQL version saves city and category and leaves seller approval pending. |
| A02 | 1 / 6 | `voice-interpret/handler.ts:749`; the rule path stored `daam do sau pachaas` as a shop name and read `chaar sau` as 100. Model numbers without supporting transcript numbers could enter a draft. | Blocker | Fixed in `dc9e0ff`. The new regressions cover echo stripping, replacing a previous name, a city answered out of order, and invented or low-confidence amounts. |
| A03 | 5 | `voice-interpret/handler.ts:175` rejected invalid model destinations without a refusal record. Five independent navigation cases initially fell to `unknown`. | High | Fixed in `7a5ccfe`. Invalid destinations are audited without raw route text. Product references remain scoped to seller-visible products. |
| A04 | 2 | `push_to_talk.dart:85`; backgrounding kept `isActive == true`. | High | Fixed in `d890fdf`. Capture generation prevents late callbacks from restarting a canceled interaction, and a second hold is ignored. |
| A05 | 6 | `market_store.dart:893`; regular Demo Mode listing saves left `marketVersion` unchanged. | High | Fixed in `68aad0f`. The regression verifies the listing stays out of the public feed before approval. |
| A06 | 6 | `market_store.dart:1042`; reducing a five-item cart after stock dropped to two threw `Insufficient stock`. | High | Fixed in `efaa7c8`. Decreases are allowed while checkout and increases retain stock validation. |
| A07 | 2 / 3 | `AndroidManifest.xml:2,44,47`; source has mic, recognition, and TTS declarations. The existing debug merged manifest predates this audit and lacks the new `MODIFY_AUDIO_SETTINGS` declaration. | Verification blocker | Automatic approval review rejected a fresh APK build because the work order also prohibits rebuilding. A verified artifact and release manifest remain open. |
| A08 | 3 | `seller_home.dart` playback recovery has a localized hint and retry. The app has no verified Android system voice-settings action. | Medium | A device check is required to confirm locale availability and appropriate settings navigation. |
| A09 | 6 | `voice-interpret/handler.ts` refuses raw instruction-like utterances. The new mock verifies instruction-like titles already in SQL results remain literal values with zero model calls. | Medium | Safe refusal preserved. Voice entry of a literal instruction-like name was not enabled. |
| A10 | 6 | `lib/main.dart:57`; synthetic startup error reached the test binding before the first screen. | High | Fixed in `2aa207f`. Failed initialization opens the existing labeled local demo. |
| A11 | 6 | `local_voice_assistant.dart:14`; `show me diyas` failed against `Clay diya` without the seed ID. | High | Fixed in `dc05802`. English and Hindi title matching both have regressions. |
| A12 | 6 | `buyer_home.dart:688`; Handloom and Art activated Textiles and Home decor. The new widget test found the misleading Handloom control. | High | Fixed in `e3c9844` by showing the supported categories. |
| A13 | 6 | `supabase_order_repository.dart:109`; a retry after an interrupted receipt lookup retains the idempotency key. | Prior high, reclassified | The key prevents duplicate checkout when the first request committed. Recovery UI for an uncertain receipt remains open and needs a hosted interruption test. |

## Evidence by surface

- **Slots and telemetry.** The tests exercise timeouts, 429, malformed JSON, invalid envelope, empty value and low confidence. A failed turn and a city-first answer keep the pending shop-name slot. Usage records include the source and counts and omit the synthetic name and raw utterance. The Flutter checklist test renders the canonical textile category in EN, HI and MR. The editable legacy confirmation dialog and live locale-switch during a phone recording remain separate checks.
- **Microphone and dictation.** Permission is requested from `PushToTalkController.startHold` and `VoiceSheet.useMicrophone`. The sheet can also enter an explicit hands-free follow-up requested by the seller. Source checks found no `catch (_)` in `recorded_speech_service.dart`, `device_speech_service.dart` or `voice_sheet.dart`. Debug errors do not populate visible exception strings. The app keeps an explicit typed and Wispr Flow path. Existing widget tests check that chunked dictation resets the enabled timer and that it starts disabled by default. The new hold test covers double start and background cancellation. A separate real microphone race with playback or a pending card needs a device.
- **Speech.** The path is `SellerHome._speak` → `FallbackTextToSpeech` → `SarvamTextToSpeech` → `voice-speak` → `AudioPlayer`. Device fallback uses `flutter_tts` or the browser. Source selects `hi-IN` and reports a missing voice as a playback error. Follow-up waits for awaited speech before opening the sheet, and the sheet has eight-second capture timeout and “बस” handling. Tests prove fallbacks and overlap handling; the actual locale pack, volume, browser gesture, silence behavior and timing need a phone or browser run. [Two-minute device check](SAATHI_DEVICE_SCRIPT.md#two-minute-speaker-and-dictation-check)
- **Navigation.** The public response carries a typed destination. Flutter checks it again and dispatches from `_handleNavigationTarget`. The test suite covers ambiguous listings with chips, a price target, back, admin denials, and pending-confirmation topic switch. The matrix identifies the remaining touch-only account utilities. [Navigation matrix](BUGHUNT.md#seller-voice-navigation-matrix--2026-12-01-audit)
- **Confirmation and reads.** The mock matrix rejects missing, expired, replayed, foreign and changed-payload confirmations for each registered mutation. The fixture SQL checks actual RLS and single-use writes. Seeded mock order count was 2 even with a model ready to return 9999. Stored product title strings were passed through as data. Existing tests verify 120/day quota and that failed confirmation leaves the checklist visible. Owner-scoped reads on hosted data and real connectivity loss were not exercised.
- **Rehearsal.** The local script exercised all 13 turns in EN and HI with the exact expected replies. The flow required seller confirmation, then independent review before the product became public. A buyer checkout created the one order used in the scripted answer. A separate widget flow switched EN to HI while shop creation was pending and checked the next prompt and checklist value. It also verified persisted demo entry, tips suppressed, logo reset, and locale retained on restart. The scripted run did not invoke audible output.
- **Coverage still open.** No fresh Android binaries or hardware tests were possible. The widget and handler runs do not cover each requested permission state and mic race end to end. The SQL and handler suites help establish isolation, but the complete two-seller read, navigation and speech traversal was not performed. Real airplane-mode and hosted outage checks are pending. The seller utilities marked touch-only in the matrix still lack voice routes. A seller starting a second shop can still reach confirmation and encounter the database uniqueness rule.

## Test integrity and tree health

- The pack changed 51 files. No tests were deleted. Review of the changed Flutter test hunks found added assertions. User-visible copy, matching rules and write authorization are unchanged by the added audit coverage. The existing SQL shop fixture received city/craft inputs and a stronger persistence assertion, documented in `804dadb`. The established navigation assertions remain and an independent set was added. No tests were skipped or disabled.
- Scans found no conflict markers or tracked diagnostic tests, logs, keystores or private-key markers. `.env.example` is the tracked template. `.env` and `.env.dev.json` are ignored and their values were not read. The app name and application ID `com.karigar.teammate` match the baseline. `pubspec.yaml` differs by the pack's `permission_handler` dependency. The pack also adds `MODIFY_AUDIO_SETTINGS` and makes the existing recorder's minimum SDK requirement explicit at API 24.
- The starting Flutter test count was 121 rather than the last Prompt 5 handoff count of 118. The later pack commits add the three cases. Deno returned the handoff's 26 tests and checked the same 25 TypeScript files. Local SQL initially applied 28 migrations.
- The prior buyer normalization assertion still checks an exact value. Its expected value changed from `diyas` to `diy` because the matcher now uses a prefix found in English product titles such as `Clay diya`. Separate assertions cover listing titles with no seed identifiers. The buyer filter test and startup test are additions.

## Hosted changes

The original pack adds no migration. The audit adds `20261201000200_voice_shop_details.sql`, a re-runnable `CREATE OR REPLACE FUNCTION` for `execute_voice_action` with the same signature. Local SQL tests exercise shop creation and earlier write and replay branches. Deploy the runtime changes from `7a5ccfe2ff2ac02e3c98e45de224fbb4bbe58f04`. [Deployment and rollback instructions](HOSTED_APPLY_PHASE7.md)

## Needs human

- Run the hosted preflight, backups, migration dry run, deploy and authenticated smoke against `karigar-dev`. No hosted database, function or secret was changed by this audit. [Owner runbook](HOSTED_APPLY_PHASE7.md)
- Approve a verification APK build explicitly if the artifact check is needed from this session. Automatic approval review rejected the requested APK build because the audit also said not to rebuild the app. A current merged release manifest remains unverified.
- On a physical phone, verify mic permission and recovery, hold and release, speaker output with Hindi voice installed, Marathi fallback, eight-second silence, and Wispr Flow keyboard behavior. Repeat the recorded script with the intended network state and record actual audio and timing. [Android script](SAATHI_DEVICE_SCRIPT.md)

## Scripted rehearsal

The records below capture the utterance sent, extracted fields, exact localized reply, checklist values, summary and confirmation state from the local test. `pending` is the first unchecked checklist field, because scripted turns do not expose the live Edge Function's `pendingSlot`. On the price turn the checklist puts category ahead of quantity, while the reply correctly asks for quantity. Spoken output for each recorded turn was **not measured**. The separate speech tests use fake device playback.

<details>
<summary>hi · 13 turns</summary>

```text
DEMO[hi] अरे, नमस्ते साथी, मेरी नई दुकान बनानी है! | pending=name | slots={} | reply=नमस्ते मीरा जी! दुकान का नाम क्या रखना है? | steps={name: null, city: null, category: null} | summary=null | confirmation=false
DEMO[hi] MEERA POTERY! | pending=city | slots={name: मीरा पॉटरी, nameEn: Meera Pottery} | reply=ठीक है। दुकान किस शहर में है? | steps={name: मीरा पॉटरी, city: null, category: null} | summary=null | confirmation=false
DEMO[hi] Jaipur mein hai, aur kaam mitti ke bartan ka hai | pending=null | slots={name: मीरा पॉटरी, nameEn: Meera Pottery, city: Jaipur, category: pottery} | reply=समझ गया। जयपुर, मिट्टी के बर्तन। सब सही है, बना दूँ? | steps={name: मीरा पॉटरी, city: Jaipur, category: pottery} | summary=null | confirmation=true
DEMO[hi] हाँ बना दो | pending=null | slots={name: मीरा पॉटरी, nameEn: Meera Pottery, city: Jaipur, category: pottery} | reply=आपकी दुकान मीरा पॉटरी बन गई है। | steps={} | summary=null | confirmation=true
DEMO[hi] एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़ | pending=price | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad} | reply=कुल्हड़ की कीमत कितनी रखनी है? | steps={name: मिट्टी का कुल्हड़, price: null, category: null, quantity: null} | summary=null | confirmation=false
DEMO[hi] ek kulhad ka daam do sau rupaye | pending=category | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 200} | reply=₹200। कितने पीस हैं? | steps={name: मिट्टी का कुल्हड़, price: 200, category: null, quantity: null} | summary=null | confirmation=false
DEMO[hi] बारह पीस हैं | pending=category | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 200, quantity: 12} | reply=12 पीस। कैटेगरी क्या रखें? | steps={name: मिट्टी का कुल्हड़, price: 200, category: null, quantity: 12} | summary=null | confirmation=false
DEMO[hi] bhai category to textile hai | pending=null | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 200, quantity: 12, category: textiles} | reply=ठीक है, कैटेगरी वस्त्र। | steps={name: मिट्टी का कुल्हड़, price: 200, category: textiles, quantity: 12} | summary=null | confirmation=false
DEMO[hi] नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन | pending=null | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 250, quantity: 12, category: pottery} | reply=ठीक किया। कीमत ₹250 और कैटेगरी मिट्टी के बर्तन। | steps={name: मिट्टी का कुल्हड़, price: 250, quantity: 12, category: pottery} | summary=यह रहा सारांश। जोड़ दूँ? | confirmation=true
DEMO[hi] हाँ जोड़ दो | pending=null | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 250, quantity: 12, category: pottery} | reply=कुल्हड़ जोड़ दिया गया। अब यह जाँच के लिए गया है। | steps={} | summary=null | confirmation=true
DEMO[hi] आज कितने ऑर्डर आए? | pending=null | slots={} | reply=आज आपके 1 ऑर्डर आए हैं, मिट्टी का कुल्हड़, ₹250। | steps={} | summary=null | confirmation=false
DEMO[hi] अब कुल्हड़ की कीमत तीन सौ कर दो | pending=null | slots={price: 300, productId: local_product_1, name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, previousPrice: 250} | reply=कुल्हड़ की कीमत ₹250 से ₹300 कर दूँ? | steps={name: मिट्टी का कुल्हड़, price: 300} | summary=null | confirmation=true
DEMO[hi] रहने दो | pending=null | slots={price: 300, productId: local_product_1, name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, previousPrice: 250} | reply=ठीक है, कुछ नहीं बदला। | steps={} | summary=null | confirmation=true
```

</details>

<details>
<summary>en · 13 turns</summary>

```text
DEMO[en] अरे, नमस्ते साथी, मेरी नई दुकान बनानी है! | pending=name | slots={} | reply=Hello Meera! What should we name your shop? | steps={name: null, city: null, category: null} | summary=null | confirmation=false
DEMO[en] MEERA POTERY! | pending=city | slots={name: मीरा पॉटरी, nameEn: Meera Pottery} | reply=Okay. Which city is your shop in? | steps={name: Meera Pottery, city: null, category: null} | summary=null | confirmation=false
DEMO[en] Jaipur mein hai, aur kaam mitti ke bartan ka hai | pending=null | slots={name: मीरा पॉटरी, nameEn: Meera Pottery, city: Jaipur, category: pottery} | reply=Got it. Jaipur, pottery. Shall I create the shop? | steps={name: Meera Pottery, city: Jaipur, category: pottery} | summary=null | confirmation=true
DEMO[en] हाँ बना दो | pending=null | slots={name: मीरा पॉटरी, nameEn: Meera Pottery, city: Jaipur, category: pottery} | reply=Your shop Meera Pottery has been created. | steps={} | summary=null | confirmation=true
DEMO[en] एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़ | pending=price | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad} | reply=How much should the kulhad cost? | steps={name: Clay kulhad, price: null, category: null, quantity: null} | summary=null | confirmation=false
DEMO[en] ek kulhad ka daam do sau rupaye | pending=category | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 200} | reply=₹200. How many pieces are there? | steps={name: Clay kulhad, price: 200, category: null, quantity: null} | summary=null | confirmation=false
DEMO[en] बारह पीस हैं | pending=category | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 200, quantity: 12} | reply=12 pieces. Which category should I use? | steps={name: Clay kulhad, price: 200, category: null, quantity: 12} | summary=null | confirmation=false
DEMO[en] bhai category to textile hai | pending=null | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 200, quantity: 12, category: textiles} | reply=Okay, textiles. | steps={name: Clay kulhad, price: 200, category: textiles, quantity: 12} | summary=null | confirmation=false
DEMO[en] नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन | pending=null | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 250, quantity: 12, category: pottery} | reply=Updated. The price is ₹250 and the category is pottery. | steps={name: Clay kulhad, price: 250, quantity: 12, category: pottery} | summary=Here is the summary. Shall I add it? | confirmation=true
DEMO[en] हाँ जोड़ दो | pending=null | slots={name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, price: 250, quantity: 12, category: pottery} | reply=The kulhad was added and sent for review. | steps={} | summary=null | confirmation=true
DEMO[en] आज कितने ऑर्डर आए? | pending=null | slots={} | reply=Today's order count is 1. Clay kulhad, ₹250. | steps={} | summary=null | confirmation=false
DEMO[en] अब कुल्हड़ की कीमत तीन सौ कर दो | pending=null | slots={price: 300, productId: local_product_1, name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, previousPrice: 250} | reply=Shall I change the kulhad price from ₹250 to ₹300? | steps={name: Clay kulhad, price: 300} | summary=null | confirmation=true
DEMO[en] रहने दो | pending=null | slots={price: 300, productId: local_product_1, name: मिट्टी का कुल्हड़, nameEn: Clay kulhad, previousPrice: 250} | reply=Okay, nothing changed. | steps={} | summary=null | confirmation=true
```

</details>

## Initial pack file inventory

Files are grouped by the prompt or follow-up commit that changed them. Files touched in more than one commit appear in each corresponding group.

```text
7125744 docs(handoff): verify Prompt 4 no user-visible Sarvam strings

docs/HANDOFF.md
e47a98a fix(voice): classify mic permission errors, support browser prompts, and add Open settings recovery

.vscode/settings.json
Dockerfile
android/app/build.gradle.kts
android/app/src/main/AndroidManifest.xml
docs/HANDOFF.md
docs/MOBILE_PREVIEW_QR.md
docs/SAATHI_DEVICE_SCRIPT.md
lib/src/core/repositories/voice_service.dart
lib/src/core/widgets/push_to_talk.dart
lib/src/core/widgets/voice_sheet.dart
lib/src/features/backend/voice/browser_mic_permission.dart
lib/src/features/backend/voice/browser_mic_permission_stub.dart
lib/src/features/backend/voice/browser_mic_permission_web.dart
lib/src/features/backend/voice/device_speech_service.dart
lib/src/features/backend/voice/mic_permission_classifier.dart
lib/src/features/backend/voice/recorded_speech_service.dart
pubspec.lock
pubspec.yaml
test/web_mic_permission_test.dart
4b7d6c9 feat(voice): extract clean answer-to-question slots with Groq and deterministic guard

docs/HANDOFF.md
lib/l10n/app_en.arb
lib/l10n/app_hi.arb
lib/l10n/app_localizations.dart
lib/l10n/app_localizations_en.dart
lib/l10n/app_localizations_hi.dart
lib/l10n/app_localizations_mr.dart
lib/l10n/app_mr.arb
lib/src/core/contracts/voice_contract.dart
lib/src/core/market_store.dart
lib/src/features/backend/voice/supabase_voice_assistant.dart
lib/src/features/seller/saathi_chrome.dart
lib/src/features/seller/seller_home.dart
lib/src/features/seller/seller_voice_confirmation.dart
supabase/functions/_shared/intents.ts
supabase/functions/_shared/pending.ts
supabase/functions/voice-interpret/handler.ts
supabase/functions/voice-interpret/slot_extraction_test.ts
test/conversational_loop_ui_test.dart
ca85c66 feat(voice): add TTS chunking, Marathi device fallback, persisted speaker toggle, and mic echo guard

docs/HANDOFF.md
lib/src/core/market_store.dart
lib/src/core/repositories/preferences_repository.dart
lib/src/core/repositories/voice_service.dart
lib/src/features/backend/local/local_preferences_repository.dart
lib/src/features/backend/voice/device_text_to_speech_native.dart
lib/src/features/backend/voice/device_text_to_speech_web.dart
lib/src/features/backend/voice/fallback_text_to_speech.dart
lib/src/features/seller/seller_home.dart
lib/src/features/seller/seller_onboarding.dart
test/saathi_spoken_reply_test.dart
50417e2 feat(voice): expand Hinglish seller navigation, allowlist hardening, and chip disambiguation

docs/HANDOFF.md
docs/SELLER_VOICE_DEVICE_SCRIPT.md
lib/src/core/contracts/seller_destination.dart
lib/src/features/backend/voice/local_voice_assistant.dart
lib/src/features/seller/saathi_chrome.dart
lib/src/features/seller/seller_home.dart
supabase/functions/_shared/intents.ts
supabase/functions/voice-interpret/navigation_40_test.ts
test/seller_voice_navigation_test.dart
1e010b7 docs(audit): add Prompt 6 bug hunt report

docs/BUGHUNT.md
f5dc2d6 fix(voice): preserve DeviceSpeechService listeners and fix PushToTalkController lifecycle races

lib/src/core/widgets/push_to_talk.dart
lib/src/features/backend/voice/device_speech_service.dart
test/push_to_talk_test.dart
test/web_mic_permission_test.dart
1d39f5a fix(edge): fix confirmation slot preservation, orderRef/nextStatus labels, and createShop craft topicSwitch

supabase/functions/_shared/intents.ts
supabase/functions/voice-interpret/handler.ts
supabase/functions/voice-interpret/slot_extraction_test.ts
54976af fix(seller): preserve checklist on confirm error, fix direct confirm/cancel re-entrancy, and clear stale sessions

lib/src/features/seller/seller_home.dart
test/conversational_loop_ui_test.dart
```

## Supabase diff

`git diff --stat 01ab0b2 -- supabase` includes added audit tests.

```text
 supabase/functions/_shared/intents.ts              | 262 ++++++-
 supabase/functions/_shared/pending.ts              |   2 +
 supabase/functions/actions-execute/handler_test.ts |  49 ++
 supabase/functions/voice-interpret/handler.ts      | 435 ++++++++++-
 supabase/functions/voice-interpret/handler_test.ts |  29 +
 .../voice-interpret/navigation_40_test.ts          | 228 ++++++
 .../voice-interpret/slot_extraction_test.ts        | 869 +++++++++++++++++++++
 .../20261201000200_voice_shop_details.sql          |  96 +++
 supabase/tests/voice_actions.sql                   |   6 +-
 9 files changed, 1925 insertions(+), 51 deletions(-)
```

## Raw gate output

PowerShell wrapped the first baseline Deno type-check message because Deno writes the check notices to stderr. The check succeeded. Trailing whitespace and terminal color controls are omitted below.

The gate after the third repair returned 121 Flutter tests, 31 Deno tests, 25 TypeScript files checked and all seven SQL suites passed. The sixth repair gate initially flagged eight missing braces in the new microphone guards. After adding those braces, the gate returned 126 Flutter tests, 33 Deno tests, 25 TypeScript files checked and all seven SQL suites passed. The final gate follows the ninth repair.

### before

<details>
<summary>dart format --output=none --set-exit-if-changed lib test</summary>

```text
Formatted 123 files (0 changed) in 1.33 seconds.
```

</details>

<details>
<summary>flutter analyze --no-pub</summary>

```text
Analyzing karigar...
No issues found! (ran in 6.6s)
```

</details>

<details>
<summary>flutter test --no-pub</summary>

```text
+104: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart: classifyMicrophoneException maps busy, missing hardware, insecure web, and unknown errors
[test] mic error (StateError): Bad state: NotReadableError: Could not start audio source
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:304:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

[test] mic error (StateError): Bad state: NotFoundError: Requested device not found
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:312:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

[test] mic error (StateError): Bad state: mediaDevices is undefined
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:320:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

[test] mic error (StateError): Bad state: unexpected codec init
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:330:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

+111: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart: DeviceSpeechService keeps status and error listeners after requestPermission and supportsLanguage
[DeviceSpeechService.onError] error_busy (permanent=false)
+121: All tests passed!
```

</details>

<details>
<summary>deno test --allow-env --allow-net --allow-read supabase/functions</summary>

```text
deno.cmd : Check supabase/functions/_shared/fixtures_test.ts
At line:2 char:322
+ ...  --version; & $denoAudit test --allow-read=supabase/functions supabas ...
+                 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (Check supabase/...ixtures_test.ts:String) [], RemoteException
    + FullyQualifiedErrorId : NativeCommandError

Check supabase/functions/_shared/guard_test.ts
Check supabase/functions/actions-execute/handler_test.ts
Check supabase/functions/voice-interpret/conversational_loop_test.ts
Check supabase/functions/voice-interpret/handler_test.ts
Check supabase/functions/voice-interpret/navigation_40_test.ts
Check supabase/functions/voice-interpret/seller_tools_test.ts
Check supabase/functions/voice-interpret/slot_extraction_test.ts
Check supabase/functions/voice-speak/handler_test.ts
Check supabase/functions/voice-transcribe/handler_test.ts
running 3 tests from ./supabase/functions/_shared/fixtures_test.ts
110 Saathi utterances reproduce their intent labels ...
------- output -------
110/110 intent labels
----- output end -----
110 Saathi utterances reproduce their intent labels ... ok (44ms)
20 held-out Saathi utterances exercise noisy phrasing, numbers and cancellation ...
------- output -------
20/20 held-out matches
----- output end -----
20 held-out Saathi utterances exercise noisy phrasing, numbers and cancellation ... ok (2ms)
20 new audit utterances preserve write and navigation intent boundaries ...
------- output -------
20/20 audit matches
----- output end -----
20 new audit utterances preserve write and navigation intent boundaries ... ok (2ms)
running 3 tests from ./supabase/functions/_shared/guard_test.ts
auth precedes rate limiting and oversize bodies never reach a vendor ... ok (49ms)
voice task correlation accepts a UUID and rejects malformed IDs ... ok (2ms)
a successful minimal audit insert preserves the refusal response ... ok (2ms)
running 2 tests from ./supabase/functions/actions-execute/handler_test.ts
tampered stored price cannot reach the business RPC ... ok (49ms)
malformed, expired and failed confirmations each leave one refusal record ... ok (3ms)
running 1 test from ./supabase/functions/voice-interpret/conversational_loop_test.ts
15 conversational Hindi/Hinglish/English utterances extract slots & mid-flow corrections ... ok (66ms)
running 9 tests from ./supabase/functions/voice-interpret/handler_test.ts
transcript fixtures preserve Hindi, Hinglish and English amounts ... ok (28ms)
fallback fills slots, supersedes a correction and executes only the revised action ... ok (57ms)
Groq uses strict structured output but mismatched amounts still require clarification ... ok (4ms)
restricted commands and JSON-in-text never reach Groq or the staging RPC ... ok (2ms)
seller read replies use the owner-scoped RPC and contain no generated numbers ... ok (1ms)
provider timeout and malformed schema use deterministic fallback, with usage events ... ok (3ms)
monthly orders, receipts, and unsupported historical sales use distinct paths ... ok (1ms)
records sarvam_mic and typed_or_flow inputPath in ai_usage_events and rejects invalid values ... ok (4ms)
navigation validates allowlisted destinations, blocks free-form admin routes, and confirms order transitions ... ok (5ms)
running 1 test from ./supabase/functions/voice-interpret/navigation_40_test.ts
40 Hindi/Hinglish/English navigation utterances + negative admin & pending-confirmation guards ... ok (89ms)
running 2 tests from ./supabase/functions/voice-interpret/seller_tools_test.ts
Hinglish stock and khata amounts become signed proposals, never direct writes ... ok (63ms)
price proposals bind a unique seller listing and use the spoken amount ... ok (12ms)
running 2 tests from ./supabase/functions/voice-interpret/slot_extraction_test.ts
12 Prompt 1 answer-to-question utterances extract clean slot values (rule fallback) ... ok (66ms)
12 Prompt 1 utterances pass with Groq mocked & strict schema, plus 12 new mixed utterances and deterministic guards ... ok (23ms)
running 1 test from ./supabase/functions/voice-speak/handler_test.ts
spoken replies use the optional Hindi Bulbul MP3 contract ... ok (57ms)
running 2 tests from ./supabase/functions/voice-transcribe/handler_test.ts
uses Saaras codemix with a bounded WAV upload ... ok (46ms)
maps upstream limits without forwarding response content ... ok (1ms)

ok | 26 passed | 0 failed (1s)

```

</details>

<details>
<summary>deno check over the TypeScript paths enumerated by rg</summary>

```text
deno.cmd : Check supabase/functions/_shared/refusal_audit.ts
At line:2 char:510
+ ... pabase/functions -g '*.ts'); & $denoAudit check @tsAudit 2>&1 | Tee-O ...
+                                  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : NotSpecified: (Check supabase/...efusal_audit.ts:String) [], RemoteException
    + FullyQualifiedErrorId : NativeCommandError

Check supabase/functions/_shared/provider_usage.ts
Check supabase/functions/_shared/pending.ts
Check supabase/functions/_shared/intents.ts
Check supabase/functions/_shared/guard_test.ts
Check supabase/functions/_shared/guard.ts
Check supabase/functions/_shared/fixtures_test.ts
Check supabase/functions/voice-capabilities/index.ts
Check supabase/functions/_shared/action_signature.ts
Check supabase/functions/voice-speak/index.ts
Check supabase/functions/voice-speak/handler_test.ts
Check supabase/functions/voice-speak/handler.ts
Check supabase/functions/actions-execute/index.ts
Check supabase/functions/actions-execute/handler_test.ts
Check supabase/functions/actions-execute/handler.ts
Check supabase/functions/voice-transcribe/index.ts
Check supabase/functions/voice-interpret/slot_extraction_test.ts
Check supabase/functions/voice-interpret/seller_tools_test.ts
Check supabase/functions/voice-interpret/navigation_40_test.ts
Check supabase/functions/voice-transcribe/handler_test.ts
Check supabase/functions/voice-interpret/index.ts
Check supabase/functions/voice-interpret/handler_test.ts
Check supabase/functions/voice-transcribe/handler.ts
Check supabase/functions/voice-interpret/handler.ts
Check supabase/functions/voice-interpret/conversational_loop_test.ts
```

</details>

<details>
<summary>node scripts/verify_phase7_sql.mjs</summary>

```text
Applied 28 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql
```

</details>

### after

<details>
<summary>dart format --output=none --set-exit-if-changed lib test</summary>

```text
Formatted 123 files (0 changed) in 1.52 seconds.
```

</details>

<details>
<summary>flutter analyze --no-pub</summary>

```text
Analyzing karigar...
No issues found! (ran in 5.5s)
```

</details>

<details>
<summary>flutter test --no-pub</summary>

```text
00:00 +0: loading C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart
00:00 +0: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +1: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +2: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +3: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +4: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +5: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +6: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +7: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +8: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +9: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +10: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +11: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +12: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +13: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +14: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +15: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +16: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:01 +17: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:03 +18: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:03 +19: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:03 +20: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:03 +21: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
00:03 +22: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/app_config_test.dart: failed hosted initialization opens the labelled local demo
Supabase startup failed (StateError)
00:04 +23: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/artisan_shop_and_discovery_test.dart: artisan storefront displays approved crafts, blocks unapproved items, and opens detail
00:04 +24: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/artisan_shop_and_discovery_test.dart: artisan storefront displays approved crafts, blocks unapproved items, and opens detail
00:04 +25: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/artisan_shop_and_discovery_test.dart: artisan storefront displays approved crafts, blocks unapproved items, and opens detail
00:04 +26: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/artisan_shop_and_discovery_test.dart: artisan storefront displays approved crafts, blocks unapproved items, and opens detail
00:05 +27: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/artisan_shop_and_discovery_test.dart: artisan storefront displays approved crafts, blocks unapproved items, and opens detail
00:06 +28: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/artisan_shop_and_discovery_test.dart: artisan storefront displays approved crafts, blocks unapproved items, and opens detail
00:06 +29: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/cart_ui_and_orders_test.dart: cart add, quantity stepper, remove and empty states on phone
00:06 +30: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/cart_ui_and_orders_test.dart: cart add, quantity stepper, remove and empty states on phone
00:07 +31: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/cart_ui_and_orders_test.dart: cart add, quantity stepper, remove and empty states on phone
00:07 +32: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/cart_ui_and_orders_test.dart: cart add, quantity stepper, remove and empty states on phone
00:07 +33: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/cart_ui_and_orders_test.dart: cart add, quantity stepper, remove and empty states on phone
00:08 +34: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/locale_architecture_test.dart: selecting Marathi renders Devanagari Marathi UI, formats INR, persists, and disables mic
00:08 +35: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/locale_architecture_test.dart: selecting Marathi renders Devanagari Marathi UI, formats INR, persists, and disables mic
00:09 +36: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/conversational_loop_ui_test.dart: live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing
00:09 +37: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/conversational_loop_ui_test.dart: live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing
00:09 +38: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/conversational_loop_ui_test.dart: live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing
00:09 +39: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/conversational_loop_ui_test.dart: live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing
00:10 +40: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/conversational_loop_ui_test.dart: live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing
00:11 +41: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/conversational_loop_ui_test.dart: live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing
00:11 +42: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/performance_benchmark_test.dart: Performance regressions: bounded image decoding, scoped cart rebuilds, and repaint isolation
00:11 +43: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/performance_benchmark_test.dart: Performance regressions: bounded image decoding, scoped cart rebuilds, and repaint isolation
00:11 +44: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/performance_benchmark_test.dart: Performance regressions: bounded image decoding, scoped cart rebuilds, and repaint isolation
00:11 +45: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:12 +46: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:12 +47: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:12 +48: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:12 +49: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:13 +50: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:14 +51: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:14 +52: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:14 +53: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:14 +54: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:15 +55: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:17 +56: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_one_spine_test.dart: typed S1 with two fake sessions and independent approvals
00:18 +57: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:18 +58: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:18 +59: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:19 +60: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:19 +61: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:19 +62: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:20 +63: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:21 +64: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:21 +65: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:21 +66: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:21 +67: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:21 +68: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:21 +69: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/phase_six_s3_and_fallbacks_test.dart: Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query
00:22 +70: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_contextual_tips_test.dart: contextual tip shows once per step, skips completed steps, opens Explain & ? for current step, and hides in demo/settings
00:22 +71: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_contextual_tips_test.dart: contextual tip shows once per step, skips completed steps, opens Explain & ? for current step, and hides in demo/settings
00:22 +72: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_contextual_tips_test.dart: contextual tip shows once per step, skips completed steps, opens Explain & ? for current step, and hides in demo/settings
00:22 +73: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_contextual_tips_test.dart: contextual tip shows once per step, skips completed steps, opens Explain & ? for current step, and hides in demo/settings
00:22 +74: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_contextual_tips_test.dart: contextual tip shows once per step, skips completed steps, opens Explain & ? for current step, and hides in demo/settings
00:23 +75: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:23 +76: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:23 +77: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:23 +78: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:23 +79: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:23 +80: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +81: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +82: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +83: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +84: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +85: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +86: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +87: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:25 +88: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/saathi_spoken_reply_test.dart: device speaks the reply when voice-speak throws
00:26 +89: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +90: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +91: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +92: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +93: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +94: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +95: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +96: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +97: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +98: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +99: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +100: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +101: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +102: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:27 +103: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:28 +104: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:28 +105: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/scripted_demo_test.dart: Continue in demo persists entry and the logo resets rehearsal data
00:29 +106: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:29 +107: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:29 +108: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:29 +109: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:30 +110: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:30 +111: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:30 +111: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart: classifyMicrophoneException maps busy, missing hardware, insecure web, and unknown errors
[test] mic error (StateError): Bad state: NotReadableError: Could not start audio source
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:304:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

[test] mic error (StateError): Bad state: NotFoundError: Requested device not found
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:312:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

[test] mic error (StateError): Bad state: mediaDevices is undefined
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:320:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

[test] mic error (StateError): Bad state: unexpected codec init
#0      main.<anonymous closure> (file:///C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart:330:20)
#1      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#2      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#3      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>

00:30 +112: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:31 +113: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:31 +114: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:31 +115: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:31 +116: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:31 +117: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:32 +118: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:32 +118: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/web_mic_permission_test.dart: DeviceSpeechService keeps status and error listeners after requestPermission and supportsLanguage
[DeviceSpeechService.onError] error_busy (permanent=false)
00:32 +119: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:32 +120: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:32 +121: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:32 +122: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:32 +123: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:33 +124: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins
00:33 +125: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/wispr_flow_voice_input_test.dart: dictated seller command uses typed_or_flow pipeline and preserves editable transcript before confirmation
00:35 +126: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: voice price-edit opens matched product editor with price focused, draft can be deleted, and order transition requires confirmation
00:36 +127: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: admin page renders persistent Saathi dock only for admins
00:36 +128: C:/Users/agnih/Downloads/karigar-teammate/karigar/karigar/test/seller_voice_navigation_test.dart: Hinglish navigation dispatcher routes cleanly, disambiguates fuzzy products with chips, and unknown commands show 3 chips
00:37 +129: All tests passed!
```

</details>

<details>
<summary>deno test --allow-env --allow-net --allow-read supabase/functions</summary>

```text
Check supabase/functions/_shared/fixtures_test.ts
Check supabase/functions/_shared/guard_test.ts
Check supabase/functions/actions-execute/handler_test.ts
Check supabase/functions/voice-interpret/conversational_loop_test.ts
Check supabase/functions/voice-interpret/handler_test.ts
Check supabase/functions/voice-interpret/navigation_40_test.ts
Check supabase/functions/voice-interpret/seller_tools_test.ts
Check supabase/functions/voice-interpret/slot_extraction_test.ts
Check supabase/functions/voice-speak/handler_test.ts
Check supabase/functions/voice-transcribe/handler_test.ts
running 3 tests from ./supabase/functions/_shared/fixtures_test.ts
110 Saathi utterances reproduce their intent labels ...
------- output -------
110/110 intent labels
----- output end -----
110 Saathi utterances reproduce their intent labels ... ok (45ms)
20 held-out Saathi utterances exercise noisy phrasing, numbers and cancellation ...
------- output -------
20/20 held-out matches
----- output end -----
20 held-out Saathi utterances exercise noisy phrasing, numbers and cancellation ... ok (1ms)
20 new audit utterances preserve write and navigation intent boundaries ...
------- output -------
20/20 audit matches
----- output end -----
20 new audit utterances preserve write and navigation intent boundaries ... ok (1ms)
running 3 tests from ./supabase/functions/_shared/guard_test.ts
auth precedes rate limiting and oversize bodies never reach a vendor ... ok (47ms)
voice task correlation accepts a UUID and rejects malformed IDs ... ok (1ms)
a successful minimal audit insert preserves the refusal response ... ok (1ms)
running 3 tests from ./supabase/functions/actions-execute/handler_test.ts
tampered stored price cannot reach the business RPC ... ok (54ms)
malformed, expired and failed confirmations each leave one refusal record ... ok (3ms)
every registered write refuses missing, expired, replayed, foreign and changed confirmations ...
------- post-test output -------
40/40 forbidden confirmation cases audited; zero write RPC calls
----- post-test output end -----
every registered write refuses missing, expired, replayed, foreign and changed confirmations ... ok (17ms)
running 1 test from ./supabase/functions/voice-interpret/conversational_loop_test.ts
15 conversational Hindi/Hinglish/English utterances extract slots & mid-flow corrections ... ok (65ms)
running 10 tests from ./supabase/functions/voice-interpret/handler_test.ts
transcript fixtures preserve Hindi, Hinglish and English amounts ... ok (24ms)
fallback fills slots, supersedes a correction and executes only the revised action ... ok (47ms)
Groq uses strict structured output but mismatched amounts still require clarification ... ok (3ms)
restricted commands and JSON-in-text never reach Groq or the staging RPC ... ok (1ms)
seller read replies use the owner-scoped RPC and contain no generated numbers ... ok (858µs)
seeded owner count wins over any model number and stored titles remain literal summary data ... ok (1ms)
provider timeout and malformed schema use deterministic fallback, with usage events ... ok (2ms)
monthly orders, receipts, and unsupported historical sales use distinct paths ... ok (845µs)
records sarvam_mic and typed_or_flow inputPath in ai_usage_events and rejects invalid values ... ok (3ms)
navigation validates allowlisted destinations, blocks free-form admin routes, and confirms order transitions ... ok (4ms)
running 2 tests from ./supabase/functions/voice-interpret/navigation_40_test.ts
non-allowlisted model destinations are rejected and audited without logging the route ... ok (43ms)
40 Hindi/Hinglish/English navigation utterances + negative admin & pending-confirmation guards ...
------- post-test output -------
NAVIGATION 40/40 established, 20/20 independent
----- post-test output end -----
40 Hindi/Hinglish/English navigation utterances + negative admin & pending-confirmation guards ... ok (32ms)
running 2 tests from ./supabase/functions/voice-interpret/seller_tools_test.ts
Hinglish stock and khata amounts become signed proposals, never direct writes ... ok (56ms)
price proposals bind a unique seller listing and use the spoken amount ... ok (9ms)
running 6 tests from ./supabase/functions/voice-interpret/slot_extraction_test.ts
independent 25-turn slot corpus, rules and mocked Groq scored separately ...
------- post-test output -------
rule_fallback miss [city] we're based in Pune → "we're based in Pune"
rule_fallback miss [productName] arrey item is Painted Mango Box → "arrey item is Painted Mango Box"
INDEPENDENT rule_fallback: 23/25, mocked calls=0
INDEPENDENT groq: 25/25, mocked calls=25
----- post-test output end -----
independent 25-turn slot corpus, rules and mocked Groq scored separately ... ok (95ms)
question echoes, out-of-task numeric answers and invented amounts cannot corrupt draft slots ... ok (2ms)
slot extraction survives timeouts, 429, invalid JSON and empty or low-confidence results without logging utterances ... ok (5ms)
shop confirmation signs a canonical category while keeping the spoken craft for review ... ok (764µs)
12 Prompt 1 answer-to-question utterances extract clean slot values (rule fallback) ... ok (3ms)
12 Prompt 1 utterances pass with Groq mocked & strict schema, plus 12 new mixed utterances and deterministic guards ... ok (16ms)
running 1 test from ./supabase/functions/voice-speak/handler_test.ts
spoken replies use the optional Hindi Bulbul MP3 contract ... ok (44ms)
running 2 tests from ./supabase/functions/voice-transcribe/handler_test.ts
uses Saaras codemix with a bounded WAV upload ... ok (44ms)
maps upstream limits without forwarding response content ... ok (1ms)

ok | 33 passed | 0 failed (1s)

```

</details>

<details>
<summary>deno check over the TypeScript paths enumerated by rg</summary>

```text
Check supabase/functions/_shared/refusal_audit.ts
Check supabase/functions/voice-capabilities/index.ts
Check supabase/functions/_shared/provider_usage.ts
Check supabase/functions/_shared/pending.ts
Check supabase/functions/_shared/intents.ts
Check supabase/functions/_shared/guard_test.ts
Check supabase/functions/_shared/guard.ts
Check supabase/functions/_shared/fixtures_test.ts
Check supabase/functions/actions-execute/handler.ts
Check supabase/functions/actions-execute/index.ts
Check supabase/functions/actions-execute/handler_test.ts
Check supabase/functions/_shared/action_signature.ts
Check supabase/functions/voice-interpret/slot_extraction_test.ts
Check supabase/functions/voice-interpret/seller_tools_test.ts
Check supabase/functions/voice-interpret/navigation_40_test.ts
Check supabase/functions/voice-interpret/index.ts
Check supabase/functions/voice-interpret/handler_test.ts
Check supabase/functions/voice-interpret/handler.ts
Check supabase/functions/voice-interpret/conversational_loop_test.ts
Check supabase/functions/voice-speak/index.ts
Check supabase/functions/voice-transcribe/index.ts
Check supabase/functions/voice-speak/handler_test.ts
Check supabase/functions/voice-transcribe/handler_test.ts
Check supabase/functions/voice-speak/handler.ts
Check supabase/functions/voice-transcribe/handler.ts
deno check exit 0 over 25 TypeScript files
```

</details>

<details>
<summary>node scripts/verify_phase7_sql.mjs</summary>

```text
Applied 29 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql
```

</details>

### Shop write regression

```text
Applied 28 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
FAIL voice_actions.sql: Confirmed shop lost its city or craft
PASS voice_daily_quota.sql
PASS voice_price.sql

After adding the migration
Applied 29 migrations
PASS rls.sql
PASS seller_tools.sql
PASS social_rls.sql
PASS storage_rls.sql
PASS voice_actions.sql
PASS voice_daily_quota.sql
PASS voice_price.sql
```
