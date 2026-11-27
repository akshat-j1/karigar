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
  - `OrderItem` & `Order` with JSON serialization (`toJson` / `fromJson`) and `DemoOrder` starter projection.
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
