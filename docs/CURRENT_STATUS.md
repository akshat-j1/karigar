# Current Status

Phase 7b (Wispr Flow friendly dictation input) and Phase 7c (Seller Studio completeness, allowlisted `SellerDestination` voice navigation, persistent Saathi dock/tour/help, and confirmed `transitionOrder` + `seller_delete_draft_product`) are implemented locally on `phase-7c-seller-voice-nav`; see [HANDOFF.md](HANDOFF.md) and [SELLER_COMPLETENESS.md](SELLER_COMPLETENESS.md). Live Edge Function re-deployment and physical phone checks remain pending.

Phase 7 repairs and current verification are recorded in [Phase 7 Audit](PHASE7_AUDIT.md). The [hosted rollout](HOSTED_APPLY_PHASE7.md) applied four migrations and deployed five Edge Functions to `karigar-dev` on 2026-11-30. Live smoke checks and the Android run are pending. The following sections retain the Phase 6 history.

Updated for Phase 6 Final Integration & Demo Prep (`phase-6-final-integration`). [Phase handoff](HANDOFF.md) · [Device test log](DEVICE_TEST_LOG.md)

Phase 6.5 reran the Edge Function mocks and all five SQL suites locally. Hosted Chrome, live providers, Flutter analysis/widget tests, and Android hardware were pending at that checkpoint. The seller's spoken order-count path now reads shop orders directly and surfaces a retry when the read fails. [Current gate and blockers](HANDOFF.md) · [Feature audit](FEATURE_AUDIT.md) · [Android run sheet](DEVICE_RUN_SHEET.md)

## 1. Fully implemented and tested

- **Onboarding, mode & explicit locale persistence**: Welcome screen (`English` / `हिन्दी` / `मराठी` Beta), persistent mode selection (`Experience.buyer` / `Experience.seller`), safe fallback on invalid persisted mode, explicit `'language_code'` persistence (migrating legacy `'hindi'` boolean preferences), and `profiles.preferred_language` (`'en'`, `'hi'`, `'mr'`) sync.
- **ARB localization & capability registry**: `AppLocalizations` (`app_en.arb`, `app_hi.arb`, `app_mr.arb` Beta with 284 paired keys verified by automated parity & placeholder checks), `LanguageCapabilities` strict runtime/UI capability gating (unsupported locales keep typed commands working and hide unavailable microphone/TTS controls; `SarvamTextToSpeech` & onboarding prompts guard non-TTS locales), expanded `localizedErrorMessage` localization (including expired session and stock exhaustion), and Indian-grouped INR formatting (`rupees()`).
- **Responsive accessibility & motion**: `motionDuration` and `adaptiveMarketRoute` honor `MediaQuery.disableAnimationsOf(context)`, interactive controls expose semantic labels and >= 48dp touch targets (including high-contrast followed markers), and all core buyer/seller/auth/dialog screens scale cleanly across `1.3x`–`2.0x` text magnification on `360x800` viewports.
- **Performance optimizations (desktop widget benchmark)**: Bounded `cacheWidth` decoding reduced decoded image cache memory from `23,529,056` bytes (6 images) to `12,121,040` bytes across 9 images, `CartIconButton` isolates cart badge rebuilds (`0` spurious rebuilds), `RepaintBoundary` isolates masonry tiles and stories, and `MarketStore._loadSocialSnapshot` parallelizes social reads. Physical mid-range Android device profiling stays logged pending hardware in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md).
- **Buyer Marketplace (Demo + Supabase verified)**:
  - Discovery masonry catalog, extended search (titles, shops, categories, descriptions, craft stories), category chips, **Following** feed filter, pull-to-refresh, loading skeletons, retryable error states, and empty-state filter reset.
  - Rich `ProductDetailPage` with multi-image carousel (`PageView` + step buttons + indicators), localized craft stories, stock status badges (`available`, `low stock`, `out of stock`), **Add to cart** with live cart count, and **Visit shop** artisan link.
  - `ArtisanShopPage` storefront (`Follow`/`Following` toggle + aggregate follower counts, studio stories strip linking to crafts, approved catalog filtering via `isOfferedForSale`).
  - `StoryCard` strip (`Artisan stories`) backed by `SocialRepository` (`LocalSocialRepository` + `SharedPreferences` follows; `SupabaseSocialRepository` reading `public_social_posts` view, `follows`, and `shop_follower_counts` RPC).
  - Multi-item `CartPage` persisted locally (`SharedPreferences`) and synced remotely (`replace_cart`), splitting checkout per shop via `place_order` with partial-failure recovery, trailing refresh resilience on committed receipts, Buyer **Order history**, and simulated-payment **Order receipt** dialogs.
- **Shared backend & Phase 6 security audit (hosted dev verified)**:
  - Independent moderation queues (`seller_profiles` + `products`), private `product-media` bucket, all 20 migrations, all 5 SQL/RLS suites, and Edge Functions (`voice-capabilities`, `voice-transcribe`, `voice-interpret`, `actions-execute`, `voice-speak`) verified on `karigar-dev`.
  - Git history, `build/web`, and `app-debug.apk` audited clean for leaked server secrets (documented in [SECURITY.md](SECURITY.md)).
- **Repeatable Demo Fixtures & Android Release Prep**:
  - Idempotent `@demo.karigar.example.com` seeding & isolated cleanup scripts (`scripts/demo_karigar_dev.sh`, `scripts/demo_seed.sql`, `scripts/demo_reset.sql`) + expanded [DEMO_GUIDE.md](DEMO_GUIDE.md).
  - `android/app/build.gradle.kts` uses `com.karigar.teammate` in this export, loads optional gitignored `android/key.properties` cleanly for `release`, keeps debug builds working, and fails explicitly rather than substituting debug keys on release builds (see [SETUP.md](SETUP.md)).

## 2. Implemented but unverified on hardware

- Physical Android phone hardware matrix in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md): APK install/cold start, `DeviceSpeechService` Hindi/Hinglish live mic capture, Sarvam STT/TTS speaker playback + echo tail timing, physical camera capture, TalkBack traversal & OS `1.3x`–`2.0x` scaling on real devices, and mid-range Android profiling (`adb devices` = 0 connected).

## 3. Mocked or simulated

- **Checkout & payments**: Demo checkout and shared-mode checkout clearly state *"Demo checkout — no real payment collected"* and record `simulated` payments alongside real inventory decrements.
- **Verification**: Seller KYC collects craft/city metadata only (no Aadhaar/PAN/real identity document storage).
- **Local demo mode & fallbacks**: Keyless Demo Mode (`LocalVoiceAssistant`, sample shops/products marked demo), editable typed voice fallback, and Simple Mode on provider failure.

## 4. Remaining before production ship

- Run the 10-item physical Android device checklist in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md) on real Android handsets.
- Create a dedicated production Supabase project (separate from `karigar-dev`), set production API keys/secrets, generate and back up a production upload keystore outside Git (`android/key.properties`), and review `app_mr.arb` with a native Marathi speaker.
