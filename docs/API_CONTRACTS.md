# Repository & Future API Contracts

## Local repository boundaries (`lib/src/core/repositories/`)

- `AuthRepository`: `currentUser`, `watchAuthState()`, `signInDemo()`, `signOut()`, `updateLanguagePreference()`.
- `SellerRepository`: `getShopById()`, `getShopForOwner()`, `upsertShopProfile()`, `submitForVerification()`.
- `CatalogRepository`: `currentPublicCatalog`, `listPublicCatalog()`, `listSellerProducts()`, `getProductById()`, `saveSellerProduct()`, `listSavedProductIds()`, `toggleSavedProduct()`.
- `OrderRepository`: `cachedOrders`, `listOrdersForShop()`, `listOrdersForBuyer()`, `placeSingleProductOrder()`, `placeCartOrder()`.
- `CartRepository`: `cachedCart`, `loadCart()`, `saveCart()`, `clearCart()`.
- `PreferencesRepository`: `isHindi`, `setHindi()`, `selectedExperience`, `setSelectedExperience()`, `savedProductIds`, `setSavedProductIds()`.
- `SpeechCaptureService`, `VoiceAssistantService`, `TextToSpeechService`: voice capture, intent validation/resolution, and optional TTS playback.

## Future Supabase & Edge Function mapping

1. **Public catalog reads (`CatalogRepository`)**: Query `products` joined with `seller_profiles` and `product_media`. Enforce `seller_profiles.approval_status = 'approved'` AND `products.moderation_status = 'approved'` in PostgreSQL RLS policies, not only in Flutter UI.
2. **Seller mutations (`SellerRepository`, `CatalogRepository`)**: Enforce `auth.uid() = owner_user_id` via RLS; sellers cannot self-approve `approval_status` or `moderation_status`.
3. **Order placement (`OrderRepository`)**: Execute via a PostgreSQL RPC/transaction that reads authoritative product prices and stock server-side, verifies seller and product approval, decrements stock atomically, and inserts `orders` + `order_items`.
4. **Voice AI (`VoiceAssistantService`)**: Forward audio/transcripts to authenticated server endpoints / Supabase Edge Functions so third-party STT, LLM, and TTS API keys stay off the client.
5. **Local persistence compatibility**: `LocalOrderRepository` reads both the starter `{'id', 'date'}` JSON format and full `Order.toJson()` records under the `SharedPreferences` `'orders'` key.
