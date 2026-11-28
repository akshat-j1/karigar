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

## Seller voice Edge Functions

All voice calls require the signed-in user's Supabase JWT. Errors use `{error: {code}}`. The server verifies the caller, rate limits by user and route, and avoids recording request bodies in logs.

| Function | Input | Output |
| --- | --- | --- |
| `voice-capabilities` | Empty JSON object | Provider availability for transcription and spoken replies |
| `voice-transcribe` | Raw `audio/wav`, canonical mono 16 kHz PCM16, up to 25 seconds | `{transcript, languageCode, latencyMs}` |
| `voice-interpret` | `{transcript, scope, clarifyToken?, conversationToken?, replaceTranscript?}` | `{kind, intent, simpleMode}` with a missing `field` and continuation IDs, or a `pendingActionId` and reviewable `slots` |
| `actions-execute` | `{pendingActionId, decision}`, with a boolean decision | `{kind, intent, entityId}`. Confirmation writes a pending shop or listing. Cancellation consumes the proposal. |
| `voice-speak` | `{text, languageCode}`, up to 400 characters | `{audio, mimeType}` with base64 MP3 |

The authenticated client cannot read stored signatures or write pending action rows. Clarification and correction replace the prior continuation. Numeric slots require an unambiguous spoken value within INR and stock bounds. Field edits use explicit labels such as `price: 25` and `quantity: 2` on separate lines. A full transcript replacement derives the slots again and requests any missing fields.

## Future backend API contracts (compatible with Bol Dukaan)

1. **Photography guidance**:
   - `PhotoQualityReport` (`lib/src/core/contracts/photo_quality.dart`) mirrors Bol Dukaan's pixel thresholds (`minWidth: 700`, `brightness: 55..215`, `minContrast: 18`, `minSharpness: 90`) for native Android camera/upload coaching before sending compressed images (`<= 512 KB`) to private draft storage.
