# Data Models

All shared contracts live in `lib/src/core/contracts/` and are exported via `lib/src/market.dart`.

## Core entities

- **User (`user_account.dart`)**: `UserAccount` (`id`, `displayName`, `phone`, `email`, `preferredLanguage`, `preferredExperience`, `roles` (`UserRole`), `authStatus` (`AuthStatus`: `unauthenticated`, `demo`, `authenticated`), `isDemo`).
- **Seller / Shop (`seller_shop.dart`)**: `SellerShop` (`id`, `ownerUserId`, `shopName`, `artisanName`, `descriptionEn/Hi`, `categories`, `city`, `state`, `imageAssets`, `approvalStatus`, `reviewOutcomeReason`, `isDemo`).
  - `SellerApprovalStatus`: `pending`, `approved`, `rejected`, `suspended`.
- **Product & Media (`product.dart`)**:
  - `Category`: `pottery`, `textiles`, `decor`.
  - `ProductModerationStatus`: `draft`, `pendingReview`, `approved`, `rejected`, `removed`.
  - `ProductMedia`: `id`, `productId`, `urlOrAsset`, `isLocalAsset`, `aspectRatio`, `sortOrder`, `altTextEn/Hi`.
  - `Product`: `id`, `en`, `hi`, `price` (INR integer), `category`, `photo`, `ratio`, `shop`, `shopId`, `sellerUserId`, `stockCount`, `moderationStatus`, `reviewOutcomeReason`, `media`, `descriptionEn/Hi`, `storyEn/Hi`, `isDemo`.
- **Cart (`cart.dart`)**: `CartItem` (`product`, `quantity`, `lineTotalInr`), immutable `Cart` (`items`, `totalItems`, `subtotalInr`, `addItem`, `updateQuantity`, `removeItem`, `clear`, `splitByShop`), and `CartCheckoutResult`.
- **Orders (`order.dart`)**:
  - `OrderStatus`: `demoPlaced`, `pending`, `confirmed`, `packed`, `shipped`, `delivered`, `cancelled`.
  - `PaymentStatus`: `simulated`, `pending`, `paid`, `failed`, `refunded`.
  - `OrderItem` and `Order` store `shopId` and optional `sellerUserId`. Older local JSON without `sellerUserId` still loads. Seller Studio renders `SellerOrderLine` from the stored item titles and unit prices.
- **Social Content (`social_content.dart`)**: `SocialPost` (`id`, `sellerShopId`, `authorUserId`, `captionEn/Hi`, `productIds`, `mediaType` (`image`/`video`), `mediaUrlOrAsset`, `isLocalAsset`, `saveCount`, `likeCount`, `isDemo`, `createdAt`).
- **Voice Assistant (`voice_contract.dart`, `seller_destination.dart`)**: `VoiceSessionState` (`idle`, `listening`, `processing`, `confirming`, `completed`, `failed`), `VoiceCommand`, `VoiceResponse` (`intentName`, `parameters`, `languageCode`, `confidence`, `requiresConfirmation`, `status`, `action`, `navigationTarget`, `isSimulated`), and `SellerDestination` (`home`, `orders`, `orderDetail`, `products`, `productEditor`, `stock`, `earnings`, `khata`, `verification`, `shopSettings`, `photoCoach`, `help`, `language`, `back`, `close`) + `SellerNavigationTarget` / `SellerScreenContext` allowlisting voice navigation (no free-form routes or admin routes).

## Verification invariant

```dart
bool isOfferedForSale(SellerShop sellerShop) =>
    sellerShop.id == shopId &&
    sellerShop.isApproved &&
    moderationStatus.isPubliclyVisible &&
    stockCount > 0;
```

Only `approved` products owned by an `approved` seller with `stockCount > 0` may appear in public buyer listings or be purchased.

## Marketplace PostgreSQL schema

| Relation | Ownership and contents |
| --- | --- |
| `profiles` | One row per Auth user. Signup creates it. Stores display name, language and the admin flag. |
| `seller_profiles` | One shop per owner. Stores localized descriptions, location, craft categories, approval state, review reason, and the simulated verification submission time. |
| `products` | Belongs to a shop. Stores Hindi and English listing text, integer INR price, stock, independent moderation status, and the moderation revision. |
| `product_media` | Product attachment metadata keyed by the private bucket object path. Draft uploads are limited to 512 KiB. |
| `saved_items`, `cart_items` | Per-user product references. Cart rows also store quantity. |
| `orders`, `order_items` | One shop per shared order. Buyer and seller IDs identify the participants. Each line snapshots the shop, seller, titles, quantity and unit price so history survives delisting. |
| `moderation_events` | Server-written events record the reviewer, target kind and ID, previous state, decision, reason, and time. |
| `khata_entries` | Shop-scoped sample customer name, integer INR amount, optional note, created time, and direction `they_owe` or `paid`. Settling an entry preserves its original amount and created time. |
| `social_posts`, `public_social_posts` | Bilingual studio story captions, linked product IDs, and image paths. `public_social_posts` restricts reads to published stories from `approved` shops. |
| `follows` | Composite primary key `(user_id, shop_id)` recording buyer shop follows for `approved` shops. |

Seller fulfillment progresses from a placed or pending order through confirmed, packed, shipped and delivered. Nonterminal orders can be cancelled. Simulated payment status is independent of fulfillment.

Stored demo receipts distinguish orders that affect seed inventory. Stock is derived from receipts until cancellation, including after restart. Older receipts without that marker continue to load. Edits to the demo seed stock last for the current session.

- **Saathi** stores signed private proposals (including `transitionOrder`) in `pending_actions` and owner-readable confirmation outcomes in `saathi_audit_log`. Provider metadata is written to service-only `ai_usage_events` (including `input_path` in `('sarvam_mic', 'typed_or_flow')`), with admin reads through `ai_task_summary`. The service-only `voice_daily_quota` row tracks provider requests by user and Asia/Kolkata date. `khata_entries.paid_at` records when an entry becomes paid and remains empty while outstanding. Historical paid rows use their entry timestamp as a proxy.
