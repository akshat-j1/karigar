# Karigar Developer Handoff Log

Primary entry point for taking over **Karigar** on physical Android devices and finishing Phase 6 M5. Keep facts accurate; never invent hardware test passes.

- **Detailed history since `75bde12`:** [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md)
- **Step-by-step phone testing instructions:** [ANDROID_DEVICE_TESTING.md](ANDROID_DEVICE_TESTING.md)
- **Hardware results checklist (currently Pending):** [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md)

---

## 1. Snapshot

- **What is Karigar:** A bilingual voice-first social commerce Flutter app (`com.boldukaan.bol_dukaan`) combining a Pinterest-inspired **Buyer Mode** feed (crafts, carousels, storefronts, stories, follows, multi-shop cart, simulated checkout, receipts) with a Hindi/Hinglish/English **Seller Studio** (voice-assisted shop/listing creation, private draft photos, inventory, orders, earnings, khata, and in-app admin moderation queues).
- **Date:** 2026-11-28
- **GitHub state:** **PR #4** merged cleanly into `main` at merge commit **`cd5fed8`** (preserving all 5 Phase 6 M1–M4 commits ending at `7fed9f3`). Currently checked out on fresh branch **`phase-6-device-testing`** created from updated `main`.
- **Development database:** **`karigar-dev`** (`qbascxzkjnnkxfmksliz`, Mumbai `ap-south-1`), configured locally in gitignored `.env.dev.json`. **Never touch unrelated production `Bol Dukaan` (`hvbxaktgknwbmwcrinvi`) or `Memora`.**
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
ANDROID_HOME="$HOME/Developer/bol-dukaan-toolchain/android" \
  ~/Developer/bol-dukaan-toolchain/flutter/bin/flutter run --dart-define-from-file=.env.dev.json

# 4. Run offline demo mode without any backend config
~/Developer/bol-dukaan-toolchain/flutter/bin/flutter run
```

When finished demonstrating or testing, clean synthetic demo rows with `./scripts/demo_karigar_dev.sh reset`. See [DEMO_GUIDE.md](DEMO_GUIDE.md) for the exact S3 demo script and [SECURITY.md](SECURITY.md) for audit details.

---

## 5. Remaining Tasks Before Public Release

1. **Physical Android Verification (M5 — Current Next Step):** Execute all 10 hardware checks on real Android phone(s) following [ANDROID_DEVICE_TESTING.md](ANDROID_DEVICE_TESTING.md) and record honest pass/fail notes in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md):
   - Clean APK install & cold start (`com.boldukaan.bol_dukaan`), microphone runtime permission & Settings recovery, Hindi/Hinglish offline Google Speech packs (`DeviceSpeechService`), live Sarvam STT WAV upload & TTS playback + echo timing, multi-turn voice clarify/correct, real camera capture & `<= 512 KiB` private photo upload, end-to-end S3 journey, TalkBack + `1.3x`–`2.0x` OS font scaling + profile-mode memory/jank, offline/Airplane Mode recovery, and screen-recorded demo video.
2. **Pre-Production Hardening (Out of Scope for Dev Branch):**
   - Have a native Marathi speaker review `lib/l10n/app_mr.arb`.
   - Provision a separate **production Supabase project** (never `karigar-dev`) with email confirmation enabled, separate API keys/HMAC secret, and `.env.prod.json`.
   - Generate and back up a permanent **release upload keystore** referenced by gitignored `android/key.properties` ([SETUP.md §7](SETUP.md#L147)), and integrate real payment/kyc compliance if moving beyond hackathon demo checkout.

---

## 6. Historical Phase Ledger

- **Phases 0–3:** Offline baseline, Supabase schema/RLS/order/storage architecture, voice Edge Functions & HMAC actions, seller verification/inventory/orders/earnings/khata. Verified offline at handoff `75bde12`.
- **Phases 4–6 (`5d8dee8`, `5301488`, `cd5fed8`):** Live `karigar-dev` + Sarvam + Groq bring-up, Buyer Cart/Checkout/ProductDetail/Storefront/Social Stories (`PR #2`), EN/HI/MR localization + a11y + performance (`PR #3`), S3 fallback suite + security/artifact audit + repeatable demo scripts + Android release signing prep (`PR #4`). Details in [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) and [CURRENT_STATUS.md](CURRENT_STATUS.md).
