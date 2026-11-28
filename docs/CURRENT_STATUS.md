# Current Status

Updated for Phase 4 Buyer Marketplace (`phase-4-buyer-marketplace`). [Phase handoff](HANDOFF.md)

## 1. Fully implemented and tested

- **Onboarding, mode & language persistence**: Welcome screen (`English` / `हिन्दी`), persistent mode selection (`Experience.buyer` / `Experience.seller`), safe fallback on invalid persisted mode, and `SharedPreferences` restoration.
- **ARB localization & capability registry**: `AppLocalizations` (`app_en.arb`, `app_hi.arb` with 225 paired keys), `LanguageCapabilities` with Marathi (`mr-IN`) Beta registry metadata (`isFeatureFlagged: true`), safe fallback to `en`, and Indian-grouped INR formatting (`rupees()`).
- **Buyer Marketplace (Demo + Supabase verified)**:
  - Discovery masonry catalog, extended search (titles, shops, categories, descriptions, craft stories), category chips, **Following** feed filter, pull-to-refresh, loading skeletons, retryable error states, and empty-state filter reset.
  - Rich `ProductDetailPage` with multi-image carousel (`PageView` + step buttons + indicators), localized craft stories, stock status badges (`available`, `low stock`, `out of stock`), **Add to cart** with live cart count, and **Visit shop** artisan link.
  - `ArtisanShopPage` storefront (`Follow`/`Following` toggle + aggregate follower counts, studio stories strip linking to crafts, approved catalog filtering via `isOfferedForSale`).
  - `StoryCard` strip (`Artisan stories`) backed by `SocialRepository` (`LocalSocialRepository` + `SharedPreferences` follows; `SupabaseSocialRepository` reading `public_social_posts` view, `follows`, and `shop_follower_counts` RPC).
  - Multi-item `CartPage` persisted locally (`SharedPreferences`) and synced remotely (`replace_cart`), splitting checkout per shop via `place_order` with partial-failure recovery, Buyer **Order history** and simulated-payment **Order receipt** dialogs.
- **Shared backend (hosted dev verified)**: Email/password Auth (with confirmation disabled in dev), session persistence, separate buyer/seller/admin accounts, independent shop verification & product moderation approvals (`public_catalog`, `public_social_posts`), private `product-media` Storage uploads & signed URLs, buyer order & cart persistence, seller fulfillment transitions, cancellation stock restore, simulated earnings, owner-only khata, all 5 SQL/RLS suites (`rls.sql`, `storage_rls.sql`, `seller_tools.sql`, `voice_actions.sql`, `social_rls.sql`), and consolidated Chrome Flutter Web verification against hosted `karigar-dev` (`ap-south-1`).
- **Voice and safety (hosted dev AI verified; hardware pending)**:
  - Seller Studio Edge Functions (`voice-capabilities`, `voice-transcribe`, `voice-interpret`, `actions-execute`, `voice-speak`) are deployed on `karigar-dev` with `ACTION_HMAC_SECRET`, `SARVAM_API_KEY`, and `GROQ_API_KEY` configured server-side.
  - Verified live Sarvam STT (`saaras:v4`), Sarvam TTS (`bulbul:v3` MP3), Groq (`openai/gpt-oss-120b`) multi-turn Hindi shop/product creation, clarification, price correction (`नहीं, बीस नहीं, पच्चीस रुपये`), `409` stale-action replay protection, HMAC execution (`actions-execute`), and live typed Seller Studio queries in connected Chrome preview.
  - 3-level voice contracts (`VoiceCapabilityLevel`), full multi-turn `VoiceSessionState` machine (`clarifying`, `confirming`, `speaking`, `manual`, etc.), `VoiceSessionConfig` (opt-in hands-free/TTS defaults), `SpokenAmountGuardrail`, `AudioTranscriptionService`, `WisprSpeechServiceStub`, and `PhotoQualityReport`.
  - Independent seller & product moderation gate (`Product.isOfferedForSale`, `LocalCatalogRepository`).
- **Seller tools (hosted dev verified)**: Guided simulated verification, independent admin queues with an audit trail, photo coaching and private draft Storage upload (`product-media`), order fulfillment, inventory, simulated earnings by period, and owner-only khata. Flutter, SQL fixtures, and hosted `karigar-dev` checks cover the seller-to-buyer publication path; a physical camera still needs verification.

## 2. Implemented but unverified on hardware

- **On-device microphone capture (`DeviceSpeechService`)**: Integrated with `speech_to_text`, unverified on physical Android hardware or an emulator (`adb devices` = 0 connected).

## 3. Mocked or simulated

- **Local demo mode**: Seed data and local demo checkout still work without configuration. Shared-mode checkout also simulates payment while persisting real order and stock changes.
- **Voice AI (`LocalVoiceAssistant`)**: Deterministic local pattern matching (`isSimulated: true`), setting `requiresConfirmation: true` for mutating intents (`createProduct`, `updateProductPrice`, etc.).
- **Wispr Flow & TTS**: `WisprSpeechServiceStub` and `NoopTextToSpeechService` honestly report unavailable/unconfigured status.

## 4. Missing (next integration milestones)

- Live physical Android microphone capture, spoken playback on phone hardware, and the physical S2 and camera/photo walkthroughs.
- Short-form video playback in artisan stories (image-first stories and shop follows are implemented in Phase 4), server-side catalog search/pagination beyond local filtering, broader conversational business intents, and Marathi ARB translations (`app_mr.arb`) pending native speaker review.
