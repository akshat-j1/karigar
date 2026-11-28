# Current Status

Updated for Phase 3 seller verification and business tools. [Phase handoff](HANDOFF.md)

## 1. Fully implemented and tested

- **Onboarding, mode & language persistence**: Welcome screen (`English` / `हिन्दी`), persistent mode selection (`Experience.buyer` / `Experience.seller`), safe fallback on invalid persisted mode, and `SharedPreferences` restoration.
- **ARB localization & capability registry**: `AppLocalizations` (`app_en.arb`, `app_hi.arb`), `LanguageCapabilities` with Marathi (`mr-IN`) Beta registry metadata (`isFeatureFlagged: true`), safe fallback to `en`, and Indian-grouped INR formatting (`rupees()`).
- **Buyer Mode & Seller Studio**: Masonry catalog, search/category filters, saved items persistence, demo checkout, Seller Studio daily metrics, demo orders list, and typed/voice command routing.
- **Shared backend (offline verification)**: Email/password Auth with session restoration, Supabase repositories, pending shop and product forms, database approval gates, shared checkout and order history for both participants. Product media has an upload helper and private storage policies. Hosted verification is pending credentials.
- **Voice and safety (offline verification)**:
  - Seller Studio has server-staged shop/product confirmation, corrections, orders and saved/products navigation, and simulated earnings cards. Sarvam, Groq, and optional playback are wired. The physical-device S2 journey is pending.
  - 3-level voice contracts (`VoiceCapabilityLevel`), full multi-turn `VoiceSessionState` machine (`clarifying`, `confirming`, `speaking`, `manual`, etc.), `VoiceSessionConfig` (opt-in hands-free/TTS defaults), `SpokenAmountGuardrail`, `AudioTranscriptionService`, `WisprSpeechServiceStub`, and `PhotoQualityReport`.
  - Independent seller & product moderation gate (`Product.isOfferedForSale`, `LocalCatalogRepository`).
- **Seller tools (offline verification)**: Guided simulated verification, independent admin queues with an audit trail, photo coaching and draft upload, order fulfillment, inventory, simulated earnings by period, and owner-only khata. Flutter and SQL fixtures cover the seller-to-buyer publication path. Hosted Storage and a physical camera still need verification.

## 2. Implemented but unverified on hardware

- **On-device microphone capture (`DeviceSpeechService`)**: Integrated with `speech_to_text`, unverified on physical Android hardware or an emulator (`adb devices` = 0 connected).

## 3. Mocked or simulated

- **Local demo mode**: Seed data and local demo checkout still work without configuration. Shared-mode checkout also simulates payment while persisting real order and stock changes.
- **Voice AI (`LocalVoiceAssistant`)**: Deterministic local pattern matching (`isSimulated: true`), setting `requiresConfirmation: true` for mutating intents (`createProduct`, `updateProductPrice`, etc.).
- **Wispr Flow & TTS**: `WisprSpeechServiceStub` and `NoopTextToSpeechService` honestly report unavailable/unconfigured status.

## 4. Missing (next integration milestones)

- Live Android capture, Sarvam and Groq requests, spoken replies, and the physical S2 and seller photo walkthroughs.
- Multi-item cart and checkout UI, broader conversational business intents, and Marathi ARB translations (`app_mr.arb`) pending native speaker review.
