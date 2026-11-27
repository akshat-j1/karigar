# Current Status

Updated after the master baseline preparation on `main`.

## 1. Fully implemented and tested

- **Onboarding, mode & language persistence**: Welcome screen (`English` / `हिन्दी`), persistent mode selection (`Experience.buyer` / `Experience.seller`), safe fallback to Welcome on invalid persisted mode, and `SharedPreferences` restoration across restarts.
- **ARB localization & locale-aware formatting**: `AppLocalizations` generated from `lib/l10n/app_en.arb` and `lib/l10n/app_hi.arb`, `LanguageCapabilities` fallback resolution, and Indian-grouped INR formatting (`rupees()`).
- **Buyer Mode**: Masonry catalog grid, category filtering, search + query normalization, save/unsave persistence, `Saved` tab, product detail screen, and demo checkout with confirmation and error handling.
- **Seller Studio**: Dashboard metrics (`Orders today`, `Demo sales today`), sample product shelf, `Demo orders` list, typed Seller Studio assistant (`todayOrders`, `showOrders`, guidance fallback), and Shop mode-switch control.
- **Moderation gate invariant**: `Product.isOfferedForSale(SellerShop)` and `LocalCatalogRepository` enforce independent seller approval, product approval, and positive stock checks.

## 2. Implemented but unverified on hardware

- **On-device microphone capture (`DeviceSpeechService`)**: Integrated with `speech_to_text` (`RECORD_AUDIO`, `INTERNET`, Android `<queries>` for `RecognitionService`), but real Android speech recognition requires an Android device or emulator with Google speech services. Error handling and typed fallback are tested via `_FailingSpeechService` in widget tests.

## 3. Mocked or simulated

- **Catalog & shops (`seed_data.dart`)**: 4 bundled sample products across 3 demo shops (`Lakshmi Pottery`, `Thread & Loom`, `Kora Studio`) using Pexels sample images.
- **Authentication (`LocalAuthRepository`)**: Single demo user (`demo_buyer_1`) with `AuthStatus.demo`; no login/OTP/session token flow yet.
- **Checkout & payments (`LocalOrderRepository`)**: Simulated orders (`OrderStatus.demoPlaced`, `PaymentStatus.simulated`) stored locally in `SharedPreferences` (`orders` key).
- **Voice AI / NLU (`LocalVoiceAssistant`)**: Deterministic English/Hindi regex matching (`isSimulated: true`), not cloud LLM or Sarvam/Wispr transcription.

## 4. Missing (planned milestones)

- Supabase client, authentication, PostgreSQL tables, RLS policies, and Storage media upload.
- Seller onboarding UI, product creation/editing UI, moderation review workflow, and server-side order transactions.
- Multi-item cart UI, artisan profile/story screens, social posts feed, and live notifications.
- Cloud STT (Wispr Flow / Sarvam AI), LLM intent extraction (Groq), and TTS playback (Sarvam / Azure).
