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
- **Cart (`cart.dart`)**: `CartItem` (`product`, `quantity`, `lineTotalInr`) and immutable `Cart` (`items`, `totalItems`, `subtotalInr`, `addItem`, `updateQuantity`, `removeItem`, `clear`).
- **Orders (`order.dart`)**:
  - `OrderStatus`: `demoPlaced`, `pending`, `confirmed`, `packed`, `shipped`, `delivered`, `cancelled`.
  - `PaymentStatus`: `simulated`, `pending`, `paid`, `failed`, `refunded`.
  - `OrderItem` and `Order` store `shopId` and optional `sellerUserId`. Older local JSON without `sellerUserId` still loads. Seller Studio renders `SellerOrderLine` from the stored item titles and unit prices.
- **Social Content (`social_content.dart`)**: `SocialPost` (`id`, `sellerShopId`, `authorUserId`, `captionEn/Hi`, `productIds`, `mediaType` (`image`/`video`), `mediaUrlOrAsset`, `saveCount`, `likeCount`, `isDemo`).
- **Voice Assistant (`voice_contract.dart`)**: `VoiceSessionState` (`idle`, `listening`, `processing`, `confirming`, `completed`, `failed`), `VoiceCommand`, `VoiceResponse` (`intentName`, `parameters`, `languageCode`, `confidence`, `requiresConfirmation`, `status`, `action`, `isSimulated`).

## Verification invariant

```dart
bool isOfferedForSale(SellerShop sellerShop) =>
    sellerShop.id == shopId &&
    sellerShop.isApproved &&
    moderationStatus.isPubliclyVisible &&
    stockCount > 0;
```

Only `approved` products owned by an `approved` seller with `stockCount > 0` may appear in public buyer listings or be purchased.

## Phase 1 PostgreSQL schema

| Relation | Ownership and contents |
| --- | --- |
| `profiles` | One row per Auth user. Signup creates it. Stores display name, language and the admin flag. |
| `seller_profiles` | One shop per owner. Stores localized descriptions, location, categories and independent approval status. |
| `products` | Belongs to a shop. Stores Hindi and English listing text, integer INR price, stock and independent moderation status. |
| `product_media` | Product attachment metadata keyed by the private bucket object path. |
| `saved_items`, `cart_items` | Per-user product references. Cart rows also store quantity. |
| `orders`, `order_items` | One shop per shared order. Buyer and seller IDs identify the participants. Each line snapshots the shop, seller, titles, quantity and unit price so history survives delisting. |
