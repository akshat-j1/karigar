# Karigar Development Progress (`75bde12` -> `cd5fed8`)

This document records the chronological engineering progression of **Karigar** from the teammate handoff at commit `75bde12` (end of offline Phase 3 verification) through the Phase 6 merge commit `cd5fed8` on `main`. For current snapshot answers and onboarding links, start with [HANDOFF.md](HANDOFF.md).

---

## 1. Starting State at the Previous Handoff (`75bde12`)

When the previous handoff was received at commit `75bde12` (`docs(config): keep the client configuration example in setup`):

- **Completed locally (offline / mock harness):**
  - **PR #1 (`b335d82`)** rebranded the prototype into Karigar while preserving `applicationId = "com.boldukaan.bol_dukaan"`.
  - **Phase 1–3 application code** existed across Buyer Mode, Seller Studio, 17 SQL migrations, 5 Edge Function skeletons/handlers, simulated seller verification, isolated JPEG draft photo coaching (`product-media` bucket), admin queues, seller order transitions, inventory edits, earnings, and private khata.
  - **Offline Windows gate passed:** `81` formatted files, `0` analyzer issues, `34` unit/widget tests, `8` mocked Deno tests, and `4` SQL suites run only against disposable local PostgreSQL fixtures.
- **Unverified at handoff (`75bde12`):**
  - **No hosted Supabase development backend existed yet** (`Supabase project linked: no`, migrations not pushed, Edge Functions not deployed, no API secrets set).
  - Real email authentication, RLS enforcement on hosted Supabase, live Storage uploads, Sarvam STT/TTS, Groq intent extraction, and Chrome Web flows had not run against live infrastructure.
  - Buyer discovery was minimal (no shopping cart UI, no multi-shop checkout, no rich product carousel/craft stories, no dedicated `ArtisanShopPage`, no social stories or follow graph).
  - No physical Android phone checks (`adb devices = 0`) had been run.

---

## 2. Hosted Backend (`karigar-dev`) & Live Voice Integration

To unblock real multi-session and AI verification without touching unrelated production databases:

- Created the dedicated development Supabase project **`karigar-dev`** (`qbascxzkjnnkxfmksliz`, region `ap-south-1` Mumbai), kept strictly separate from unrelated production **Bol Dukaan** (`hvbxaktgknwbmwcrinvi`) and **Memora**.
- Pushed all migrations remotely, configured server-side Edge Function secrets (`ACTION_HMAC_SECRET`, `SARVAM_API_KEY`, `GROQ_API_KEY`—never bundled in Flutter assets or Git), and deployed all five Edge Functions:
  - `voice-capabilities`
  - `voice-transcribe` (`POST https://api.sarvam.ai/speech-to-text`, `saaras:v4`, `codemix`, canonical 16 kHz mono PCM16 WAV capped at 25s)
  - `voice-interpret` (`POST https://api.groq.com/openai/v1/chat/completions`, `openai/gpt-oss-120b` strict JSON schema + deterministic Hindi/Hinglish/English slot validation & HMAC staging via `stage_voice_action`)
  - `actions-execute` (verifies HMAC-SHA256 signature and calls `execute_voice_action` under caller identity)
  - `voice-speak` (`POST https://api.sarvam.ai/text-to-speech`, `bulbul:v3`, `shubh`, MP3 capped at 400 chars)
- Verified live Auth sign-up/sign-in, Seller Studio storage uploads, Sarvam STT/TTS API responses, Groq multi-turn slot clarification and inline price correction (`"नहीं, बीस नहीं, पच्चीस रुपये"`), `409` stale-token replay denial, and connected Flutter Web builds in Chrome (`d29ffc6`, `2354eec`, `df7c797`).

---

## 3. Phase 4 — Buyer Marketplace (`PR #2` -> `5d8dee8`)

Branch `phase-4-buyer-marketplace` (`31cad4b`..`db3e5fa`, 11 commits) upgraded Buyer Mode into a full social marketplace:

| Commit Area | Key Capabilities Implemented | Verification |
| --- | --- | --- |
| `31cad4b`, `c7777c6`, `f89146d` | Persistent multi-item `CartPage` (local `SharedPreferences` + Supabase `replace_cart` RPC), live Buyer cart badge, quantity/removal controls, multi-shop splitting via per-shop atomic `place_order` RPCs with partial-failure recovery and retry keys, labeled **"Demo checkout — no real payment collected"**, and Buyer **Order history** + receipts | Widget tests + SQL stock lock + Chrome E2E |
| `2acd064`, `86fad4f` | `ProductDetailPage` (multi-photo `PageView` carousel, craft story, stock states, Add to cart, Visit shop) and `ArtisanShopPage` storefront + search across titles, shops, categories, descriptions, and stories | Widget tests + Chrome E2E |
| `43998f9`, `2d5b375` | Artisan studio stories (`SocialRepository`, `StoryCard`) and shop follow/unfollow graph (`20261128001800_social_stories_and_follows.sql` + `20261128001900_public_social_posts_view.sql` adding `public_social_posts` `security_invoker = true` view and `shop_follower_counts` RPC) + **Following** discovery filter | `social_rls.sql` + widget + Chrome E2E |

- Independent Phase 4 security/code review surfaced and fixed story moderation leakage on `public_social_posts`, cross-tenant story media path scoping, and Snackbar stacking (`2d5b375`), before merging cleanly into `main` via merge commit **`5d8dee8`** (`47/47` Flutter tests passing).

---

## 4. Phase 5 — Multilingual Support, Accessibility & Performance (`PR #3` -> `5301488`)

Branch `phase-5-multilingual-polish` (`bec298b`..`dfa2b3f`, 6 commits) expanded localization and accessibility:

- **`bec298b` Localization Audit & Parity:** Localized remaining hardcoded strings, error messages, and semantic labels across `app_en.arb` and `app_hi.arb` with automated ARB key and placeholder parity tests (`test/localization_parity_test.dart`).
- **`9e97329` Explicit Locale Architecture:** Replaced legacy boolean `hindi` preference with explicit `'language_code'` storage (with seamless legacy migration) and added `20261128002000_profile_language_marathi.sql` extending `profiles.preferred_language` check constraint to `('en', 'hi', 'mr')`.
- **`a9e7ea9` Marathi Beta & Capability Matrix:** Added Devanagari Marathi translations in `app_mr.arb` (231 paired keys across EN/HI/MR), Indian-grouped INR formatting (`rupees()`), and honest capability gating in `LanguageCapabilities` so Marathi disables unavailable mic/TTS paths cleanly while preserving typed voice commands.
- **`eabada6`, `590d7d6` Motion, Accessibility & Performance:** Added Reduced Motion (`MediaQuery.disableAnimationsOf`) routing/durations, `>= 48dp` interactive targets, semantic labels, overflow-free `1.3x`–`2.0x` text scaling on `360x800` viewports, container-bounded `cacheWidth` decoding (`23,529,056` bytes -> `12,121,040` bytes in desktop widget benchmark), `CartIconButton` rebuild scoping (`0` spurious tile/home rebuilds), and `RepaintBoundary` wrappers (`performance_benchmark_test.dart`, `motion_and_accessibility_test.dart`).
- **Review & Merge (`dfa2b3f` -> `PR #3` / `5301488`):** Addressed review fixes and verified **73/73** Flutter tests, 5 SQL suites on `karigar-dev`, Web/APK builds, and consolidated Chrome E2E before merging into `main`.

---

## 5. Phase 6 (M1–M4) — Final Integration, Security Audit, Demo & Release Prep (`PR #4` -> `cd5fed8`)

Branch `phase-6-final-integration` (`44f960f`..`7fed9f3`, 5 commits) ran under feature freeze to harden reliability and demo/release readiness:

1. **`44f960f` (M1 — Full S3 Journey & Error Fallbacks):**
   - Built [test/phase_six_s3_and_fallbacks_test.dart](../test/phase_six_s3_and_fallbacks_test.dart) covering Hindi voice clarify/confirm -> pending product isolation -> independent admin shop/product approval -> multi-shop buyer cart checkout & stock decrement -> seller order voice query (`"आज कितने ऑर्डर आए?"`), plus forced failure scenarios (offline retry, Edge `5xx` Simple Mode + blocked unconfirmed writes, mic permission denied, expired JWT, out-of-stock race, concurrent submit guard).
   - Hardened localized error mapping in `localized_labels.dart`, `product_detail_page.dart`, `cart_page.dart`, and `seller_home.dart`.
2. **`88ae488` (M2 — Security & Reliability Audit):**
   - Ran full-repo RLS/RPC, Storage, Edge Function, Git history, and compiled artifact (`build/web/main.dart.js`, `app-debug.apk` `kernel_blob.bin`) secret scans; ran `deno test --no-check supabase/functions` (`8/8`), `deno check`, and all 5 SQL suites on `karigar-dev`.
   - Fixed trailing post-checkout `refresh()` exceptions masking committed `CartCheckoutResult` receipts (`MarketStore.checkoutCart`) and added runtime non-TTS locale guards (`SarvamTextToSpeech`, `SellerOnboarding`) so Marathi never sends invalid language codes to `voice-speak`. Documented findings in [SECURITY.md](SECURITY.md).
3. **`b6836a9` (M3 — Repeatable Dev Demo & Guide):**
   - Added idempotent `karigar-dev`-only fixture scripts ([scripts/demo_karigar_dev.sh](../scripts/demo_karigar_dev.sh), [scripts/demo_seed.sql](../scripts/demo_seed.sql), [scripts/demo_reset.sql](../scripts/demo_reset.sql)) scoped exclusively to `@demo.karigar.example.com` with runtime password input (no hardcoded secrets) and expanded [DEMO_GUIDE.md](DEMO_GUIDE.md).
4. **`4b3ef10` (M4 — Android Release Signing Prep):**
   - Updated [android/app/build.gradle.kts](../android/app/build.gradle.kts) to preserve `com.boldukaan.bol_dukaan` and debug builds while loading optional external gitignored `android/key.properties` for `release` and failing explicitly if release signing is missing (never silently signing release artifacts with debug keys). Expanded [SETUP.md](SETUP.md#L147) with keystore backup steps and strict `karigar-dev` vs. future production separation.
5. **`7fed9f3` (M5 Preparation & Final Verification):**
   - Authored the 10-item handset verification checklist in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md), completed consolidated Chrome E2E on `http://127.0.0.1:4173` against `karigar-dev` (`0` leftover demo rows after reset), verified `102` formatted files, `0` analyzer issues, and **79/79** Flutter tests, and merged via **PR #4** (`cd5fed8`). Created branch `phase-6-device-testing` for physical Android hardware testing.

---

## 6. Feature Verification Matrix

| Capability | Status | Details |
| --- | --- | --- |
| Buyer discovery, cart, multi-shop orders, receipts, follows, stories | **Implemented & Live-Verified (Web/SQL/Test)** | Real Supabase Postgres + Storage + RLS (`karigar-dev`); simulated payment (`Demo checkout — no real payment collected`) |
| Email auth, Admin moderation queues, Seller inventory/khata/earnings | **Implemented & Live-Verified (Web/SQL/Test)** | Real `profiles.is_admin`, `moderation_events`, row-locked stock/order RPCs; KYC collects craft/city metadata only |
| Sarvam STT/TTS, Groq slot extraction, HMAC `actions-execute` | **Live API & Chrome Fallback Verified; Handset Audio Pending** | Real `voice-*` Edge Functions verified; live phone microphone (`DeviceSpeechService`/`record`) & speaker playback await physical Android hardware |
| Offline Demo Mode & Typed Studio Commands | **Implemented & Verified** | Keyless `local_*` repositories, `Demo data` badges, editable typed sheet when mic or AI providers are unavailable |
| English (`en`) & Hindi (`hi`) UI + Voice | **Implemented & Verified (Web/Widget)** | Physical phone Google Speech offline packs & Hindi acoustic accuracy still pending handset test |
| Marathi (`mr`) UI & Locale Persistence | **Beta (UI Only)** | 231 ARB keys (`app_mr.arb`, awaiting native speaker review); mic capture and TTS intentionally disabled |
| Android Physical Camera, Mic, TalkBack, Frame/Mem Profiling | **Pending Physical Hardware** | Tracked honestly as `Pending` in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md); `adb devices = 0` on dev Mac |

---

## 7. Key Decisions & Deliberately Deferred Features

- **Edge Functions over separate Next.js API:** Implemented `voice-*` and `actions-execute` as Supabase Edge Functions (`D1`) so no third-party keys ever enter Flutter builds or `.env.dev.json`.
- **Simulated payments & craft KYC (`D2`, `D3`, `D7`):** Email + password auth (`Confirm email` off in dev), demo-only payment records, and non-PII seller verification prioritize safe evaluation over payment gateway / Aadhaar collection.
- **Wispr Flow behind stub (`D4`):** `WisprSpeechServiceStub` stays inert until partner API access is confirmed; Sarvam `saaras:v4` + `bulbul:v3` is the active voice provider.
- **Short-form video playback & server pagination:** Deferred per Phase 4/6 scope freeze; stories support artisan images and craft links (`public_social_posts`), and search filters the loaded catalog.
- **Permanent production keystore & prod Supabase project:** Intentionally deferred until final ship approval; release builds fail loudly rather than bundling debug keys or `karigar-dev` config as production.

---

## 8. Blocked Only by Physical Android Hardware

The entire Phase 6 M5 handset checklist in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md) remains open until executed on real Android phone(s):
1. Clean `app-debug.apk` install & cold start on device.
2. OS `RECORD_AUDIO` runtime permission dialog & permanent-denial Settings recovery.
3. Live Android microphone Hindi/Hinglish STT (`DeviceSpeechService`) & Sarvam WAV recording upload latency.
4. Phone speaker Sarvam TTS playback (`bulbul:v3`) and mic-mute echo suppression.
5. Physical camera photo capture (`image_picker`), EXIF strip / `<= 512 KiB` upload, and gallery fallback.
6. End-to-end one- or two-phone Seller -> Admin -> Buyer -> Seller S3 test + TalkBack / OS `1.3x`–`2.0x` font scaling / profile-mode frame & memory check + screen-recorded hackathon demo.
