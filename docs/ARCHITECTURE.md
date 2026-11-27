# Starter architecture

Build one Android Flutter app with distinct buyer and seller homes. Flutter owns navigation and localization. `MarketStore` is the shared local data boundary for preferences, saved products and simulated orders. `VoiceInput` wraps device speech recognition, and a small deterministic command handler answers supported questions from the store. Seed imagery is bundled for offline browsing.

1. Implement mode selection and both homes.
2. Connect discovery, product detail, simulated checkout and the seller's order summary.
3. Add speech input with a typed fallback, then verify a smoke path and build Android.

## Priorities

- Starter: language and mode selection, masonry catalog, seller snapshot, saved products, demo order and voice input.
- Next: account and shop onboarding, product drafting with media, and independent seller/product review.
- Later: social content, analytics, production payments and verification.

The starter journey is Explore → open a product → place a demo order → switch to Seller Studio → see the new order or ask for today's count. The local dataset represents one sample shop and one demo shopper.

## Team boundaries

Buyer work lives in `buyer.dart`, seller work in `seller.dart`, and data/voice work behind `market.dart` and `voice.dart`. For a future backend, start with `profiles`, `seller_profiles`, `products`, `product_media`, `saved_items`, `orders` and `order_items`. Verify seller and product approval independently at public reads, enforce ownership with RLS, and create orders via a stock-checking transaction. The starter has no backend credentials or network API keys. Android speech availability is device dependent.
