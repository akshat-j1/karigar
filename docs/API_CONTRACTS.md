# Repository & Future API Contracts

## Local repository boundaries (`lib/src/core/repositories/`)

- `AuthRepository`: `currentUser`, `watchAuthState()`, `signInDemo()`, `signOut()`, `updateLanguagePreference()`.
- `SellerRepository`: `getShopById()`, `getShopForOwner()`, `upsertShopProfile()`, `submitForVerification()`.
- `CatalogRepository`: `currentPublicCatalog`, `listPublicCatalog()`, `listSellerProducts()`, `getProductById()`, `saveSellerProduct()`, `listSavedProductIds()`, `toggleSavedProduct()`.
- `OrderRepository`: `cachedOrders`, `listOrdersForShop()`, `listOrdersForBuyer()`, `placeSingleProductOrder()`, `placeCartOrder()`.
- `CartRepository`: `cachedCart`, `loadCart()`, `saveCart()`, `clearCart()`.
- `PreferencesRepository`: `isHindi`, `setHindi()`, `selectedExperience`, `setSelectedExperience()`, `savedProductIds`, `setSavedProductIds()`.
- `SpeechCaptureService`, `AudioTranscriptionService`, `VoiceAssistantService`, `TextToSpeechService`: interchangeable live/recorded STT, multi-turn intent resolution + confirmation, and optional TTS playback.

## Reusable backend API contracts (compatible with Bol Dukaan)

1. **Voice pipeline**:
   - `POST /api/voice/transcribe`: authenticated native audio upload (`<= 25s`) -> Sarvam `saaras:v4` (or partner Wispr), returning `{ transcript, languageCode, latencyMs }`.
   - `POST /api/voice/interpret`: transcript + optional `clarifyToken` / `confirmToken` / `conversationToken` -> Groq `gpt-oss-120b` + deterministic offline fallback + server-side transcript money/quantity verification -> returns `answer`, `clarify`, `confirmation`, `navigate`, `photo_action`, `repeat_confirmation`, or `cancelled`.
   - `POST /api/actions/execute`: submits `{ pendingActionId, decision }` (never client-mutable payload) to single-use HMAC-verified `execute_pending_action` RPC.
   - `POST /api/voice/speak`: server-side Azure Neural TTS returning `audio/mpeg` (`hi-IN-SwaraNeural`, `en-IN-NeerjaNeural`, `mr-IN-AarohiNeural`).
2. **Marketplace & moderation**:
   - Public catalog reads enforce `seller_profiles.approval_status = 'approved'` AND `products.moderation_status = 'approved'` in PostgreSQL RLS.
   - `POST /api/checkout` executes atomic `place_order(...)` RPC with idempotency key, `FOR UPDATE` stock locks, and server-side price calculation.
3. **Photography guidance**:
   - `PhotoQualityReport` (`lib/src/core/contracts/photo_quality.dart`) mirrors Bol Dukaan's pixel thresholds (`minWidth: 700`, `brightness: 55..215`, `minContrast: 18`, `minSharpness: 90`) for native Android camera/upload coaching before sending compressed images (`<= 512 KB`) to private draft storage.
