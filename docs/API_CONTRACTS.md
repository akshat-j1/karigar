# Repository & Future API Contracts

## Repository boundaries (`lib/src/core/repositories/`)

- `AuthRepository`: `currentUser`, `watchAuthState()`, `signUp(email, password)`, `signIn(email, password)`, `signInDemo()`, `signOut()`, `updateLanguagePreference()`. Signup returns null if the account must confirm its email.
- `SellerRepository`: `getShopById()`, `getShopForOwner()`, `upsertShopProfile()`, `submitForVerification()`.
- `CatalogRepository`: `currentPublicCatalog`, `listPublicCatalog()`, `listSellerProducts()`, `getProductById()`, `saveSellerProduct()`, `listSavedProductIds()`, `toggleSavedProduct()`.
- `OrderRepository`: `cachedOrders`, `listOrdersForShop()`, `listOrdersForBuyer()`, `placeSingleProductOrder()`, `placeCartOrder()`.
- `CartRepository`: `cachedCart`, `loadCart()`, `saveCart()`, `clearCart()`.
- `PreferencesRepository`: `isHindi`, `setHindi()`, `selectedExperience`, `setSelectedExperience()`, `savedProductIds`, `setSavedProductIds()`.
- `SpeechCaptureService`, `AudioTranscriptionService`, `VoiceAssistantService`, `TextToSpeechService`: interchangeable live/recorded STT, multi-turn intent resolution + confirmation, and optional TTS playback.

## Supabase API used by the app

- `public_catalog` returns products from approved shops, with independent product approval and stock greater than zero. Sellers read their own listings through `products`, including pending ones.
- `review_shop(p_shop_id, p_status, p_reason?)` and `review_product(p_product_id, p_status, p_reason?)` return the updated row. The current user must have `profiles.is_admin`.
- `place_order(p_idempotency_key, p_items)` accepts an array of `{product_id, quantity}` for a single shop and returns the order header. Fetch the order with its `order_items` in a separate read under RLS. Replaying a buyer's key with equivalent items returns the existing order. Reusing it for different items fails. The database derives price, shop, stock and seller, and writes the header and item snapshots in one transaction.
- `replace_cart(p_items)` atomically replaces the authenticated user's saved cart quantities. Checkout separately validates availability and price.
- `SupabaseProductMediaUpload.upload(...)` accepts JPEG, PNG and WebP up to 5 MiB. It writes to the private `product-media` bucket at `{auth.uid()}/{product_id}/{filename}` and registers the attachment on the pending listing.

## Future backend API contracts (compatible with Bol Dukaan)

1. **Voice pipeline**:
   - `POST /api/voice/transcribe`: authenticated native audio upload (`<= 25s`) -> Sarvam `saaras:v4` (or partner Wispr), returning `{ transcript, languageCode, latencyMs }`.
   - `POST /api/voice/interpret`: transcript + optional `clarifyToken` / `confirmToken` / `conversationToken` -> Groq `gpt-oss-120b` + deterministic offline fallback + server-side transcript money/quantity verification -> returns `answer`, `clarify`, `confirmation`, `navigate`, `photo_action`, `repeat_confirmation`, or `cancelled`.
   - `POST /api/actions/execute`: submits `{ pendingActionId, decision }` (never client-mutable payload) to single-use HMAC-verified `execute_pending_action` RPC.
   - `POST /api/voice/speak`: server-side Azure Neural TTS returning `audio/mpeg` (`hi-IN-SwaraNeural`, `en-IN-NeerjaNeural`, `mr-IN-AarohiNeural`).
2. **Photography guidance**:
   - `PhotoQualityReport` (`lib/src/core/contracts/photo_quality.dart`) mirrors Bol Dukaan's pixel thresholds (`minWidth: 700`, `brightness: 55..215`, `minContrast: 18`, `minSharpness: 90`) for native Android camera/upload coaching before sending compressed images (`<= 512 KB`) to private draft storage.
