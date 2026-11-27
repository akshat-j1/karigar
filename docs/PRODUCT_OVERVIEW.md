# Product Overview

Karigar is one Flutter Android application providing two distinct, first-class experiences backed by shared domain models:

1. **Buyer Mode (`BuyerHome`)**: A warm, visual masonry discovery feed (`flutter_staggered_grid_view`) with category chips, text/voice search, saved items, product details, and clearly labeled demo checkout.
2. **Seller Mode (`SellerHome`)**: A calm, voice-first **Seller Studio** with daily order and demo sales snapshots, an "Ask your studio" microphone/typed assistant, demo order history, and shop controls.

## Core principles

- **Dual experience, shared data**: Buyers and sellers operate on one underlying domain model (`UserAccount`, `SellerShop`, `Product`, `Order`) while keeping navigation and UI tailored to each mode.
- **Mode separation from authorization**: Choosing Seller Mode in the UI (`Experience.seller`) is a session preference only; publishing products for sale requires independent seller approval and product moderation approval (`Product.isOfferedForSale`).
- **Multilingual first**: English and Hindi ARB localizations (`lib/l10n/`) are supported across core flows, with an extensible capability matrix for additional Indian languages.
- **Voice with typed fallback**: Every voice action provides an accessible typed path.

See [PRODUCT_SPEC.md](PRODUCT_SPEC.md) for the original starter scope table and [DEMO_GUIDE.md](DEMO_GUIDE.md) for the interactive walkthrough.
