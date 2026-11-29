# Repository & Future API Contracts

## Repository boundaries (`lib/src/core/repositories/`)

- `AuthRepository`: `currentUser`, `watchAuthState()`, `signUp(email, password)`, `signIn(email, password)`, `signInDemo()`, `signOut()`, `updateLanguagePreference()`. Signup returns null if the account must confirm its email.
- `SellerRepository`: `getShopById()`, `getShopForOwner()`, `upsertShopProfile()`, `submitForVerification()`.
- `CatalogRepository`: `currentPublicCatalog`, `listPublicCatalog()`, `listSellerProducts()`, `getProductById()`, `saveSellerProduct()`, `deleteDraftProduct()`, `listSavedProductIds()`, `toggleSavedProduct()`.
- `OrderRepository`: `cachedOrders`, `listOrdersForShop()`, `listOrdersForBuyer()`, `placeSingleProductOrder()`, `placeCartOrder()`.
- `CartRepository`: `cachedCart`, `loadCart()`, `saveCart()`, `clearCart()`.
- `SocialRepository`: `currentStories`, `currentFollowedShopIds`, `currentFollowerCounts`, `listStories()`, `listFollowedShopIds()`, `toggleFollowShop()`, `getFollowerCounts()`.
- `PreferencesRepository`: `languageCode`, `setLanguageCode()`, `isHindi`, `setHindi()`, `selectedExperience`, `setSelectedExperience()`, `savedProductIds`, `setSavedProductIds()`, `saathiTourCompleted`, `setSaathiTourCompleted()`.
- `SpeechCaptureService`, `AudioTranscriptionService`, `VoiceAssistantService`, `TextToSpeechService`: interchangeable live/recorded STT, multi-turn intent resolution + confirmation, and optional TTS playback.

## Supabase API used by the app

- `public_catalog` returns products from approved shops, with independent product approval and stock greater than zero. Sellers read their own listings through `products`, including pending ones.
- `place_order(p_idempotency_key, p_items)` accepts an array of `{product_id, quantity}` for a single shop and returns the order header. Multi-shop checkout splits the cart by shop client-side and calls `place_order` once per shop, removing each completed shop immediately from cart state so partial failures can be retried safely without duplicate orders. Fetch the order with its `order_items` in a separate read under RLS. Replaying a buyer's key with equivalent items returns the existing order. Reusing it for different items fails. The database derives price, shop, stock and seller, and writes the header and item snapshots in one transaction.
- `replace_cart(p_items)` atomically replaces the authenticated user's saved cart quantities. Checkout separately validates availability and price.
- `public_social_posts` is a `security_invoker = true` view over `social_posts` returning only published stories from `approved` shops (`approval_status = 'approved'`). Authenticated buyers follow/unfollow approved shops through `follows`, and `shop_follower_counts(p_shop_ids)` (`SECURITY DEFINER`, `set search_path = ''`) returns aggregate follower counts for approved shops only.
- Product photos are prepared as JPEG at most 512 KiB and saved to the private `product-media` bucket at `{auth.uid()}/{product_id}/{filename}`. Upload and metadata policies restrict new media to owned pending or draft listings, while `social_object_public_read` exposes signed story images only for published posts owned by approved shops matching `{auth.uid()}/{id}/{file}`.

## Seller verification and business tools

| Operation | Contract |
| --- | --- |
| `submit_seller_verification_form(p_shop_name, p_artisan_name, p_city, p_category)` | Atomically creates or updates the caller’s shop, submits it for review, and clears any previous rejection reason. The returned pending row includes the submission timestamp. |
| `is_market_admin()` | Reads the signed-in profile's admin capability. Admins can list pending shops and products and view attached draft photos. |
| `admin_review_seller(p_shop_id, p_status, p_reason, p_expected_submission)` and `admin_review_product(p_product_id, p_status, p_reason, p_expected_revision)` | Apply independent decisions to the reviewed versions. Rejection requires a reason. Refresh the queue when a version has changed. |
| `seller_transition_order(p_order_id, p_status)` | The seller can progress pending orders through confirmed, packed, shipped, and delivered. Cancelling a nonterminal order restores its quantities once. |
| `seller_voice_order_reference(p_reference)` | Resolves an owned order by full UUID or unambiguous 8-hex-character short reference (`SECURITY INVOKER`, `search_path = ''`, `authenticated` execute). |
| `seller_delete_draft_product(p_product_id)` | Owner (`auth.uid()`) deletes an owned non-approved (`draft`, `pending_review`, `rejected`) listing that has zero `order_items` (`SECURITY DEFINER`, `search_path = ''`) and logs to `saathi_audit_log`. |
| `seller_set_stock(p_product_id, p_stock)` | Owner sets an integer from 0 to 100,000. Zero inventory hides an otherwise eligible listing. |
| `seller_earnings(p_shop_id)` | Returns integer INR fields `today`, `seven_days`, and `thirty_days` from order snapshots, excluding cancellations. Windows include the current day in Asia/Kolkata. |
| `khata_entries`, `seller_mark_khata_paid` | Owners can list and add entries for their shop, and settle an outstanding entry by ID. |

## Seller voice Edge Functions

All voice calls require the signed-in user's Supabase JWT. Errors use `{error: {code}}`. The server verifies the caller, rate limits by user and route, and avoids recording request bodies in logs. Send the same optional UUID as `x-voice-task-id` to correlate provider usage across requests. Successful responses echo it or supply a new request ID.

| Function | Input | Output |
| --- | --- | --- |
| `voice-capabilities` | Empty JSON object | Provider availability for transcription and spoken replies |
| `voice-transcribe` | Raw `audio/wav`, canonical mono 16 kHz PCM16, up to 25 seconds | `{transcript, languageCode, latencyMs}` |
| `voice-interpret` | `{transcript, scope, inputPath?, clarifyToken?, conversationToken?, replaceTranscript?}` (`inputPath`: `'sarvam_mic'` \| `'typed_or_flow'`) | `{kind, intent, simpleMode}` with allowlisted `destination` (`navigate`), a missing `field` and continuation IDs, a `pendingActionId` and reviewable `slots` (including `transitionOrder`), or SQL-derived `summary` for seller reads |
| `actions-execute` | `{pendingActionId, decision}`, with a boolean decision | `{kind, intent, entityId}`. Confirms pending creation, price/stock/order-status edits (`seller_transition_order`), a receivable, or settlement of the specific outstanding entry bound to the proposal. Cancellation consumes the proposal. |
| `voice-speak` | `{text, languageCode}`, up to 400 characters | `{audio, mimeType}` with base64 MP3 |

The authenticated client cannot read stored signatures or write pending action rows. Clarification and correction replace the prior continuation. Numeric slots require an unambiguous spoken value within INR and stock bounds. Field edits use explicit labels such as `price: 25` and `quantity: 2` on separate lines. A full transcript replacement derives the slots again and requests any missing fields.

“stock 10 कर दो” uses the sole product when the shop has one listing. Multiple listings require a product name. Khata voice turns collect a customer name and a reconciled amount. Voice payment settles an outstanding entry only when exactly one name and amount match. The typed path can select an entry directly.

## Future backend API contracts

1. **Photography guidance**:
   - `PhotoQualityReport` (`lib/src/core/contracts/photo_quality.dart`) uses these pixel thresholds (`minWidth: 700`, `brightness: 55..215`, `minContrast: 18`, `minSharpness: 90`) for native Android camera/upload coaching before sending compressed images (`<= 512 KB`) to private draft storage.

Phase 7 seller reads call the owner-scoped order, sales, money, low-stock and top-product RPCs. The client renders the returned fields using localized templates. A confirmed price write binds one owned product and validates an integer INR price from 1 through 10,000,000. Rename uses the existing seller verification lock. Provider calls share a 120-call account allowance per Asia/Kolkata day and return `daily_voice_quota` when exhausted.

The money summary counts settled entries by `paid_at` and keeps the outstanding balance separate. Migration backfill uses the original entry date for historically paid records with no settlement time.
