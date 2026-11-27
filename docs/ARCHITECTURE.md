# Architecture

## Layer layout

```text
lib/
  main.dart                                  # App entrypoint, MaterialApp, Welcome screen
  l10n/
    app_en.arb, app_hi.arb                   # Flutter ARB localization resources
    app_localizations*.dart                  # Generated AppLocalizations
  src/
    market.dart                              # Public barrel export for store, contracts, repositories
    core/
      contracts/                             # Immutable typed domain models & moderation invariants
      localization/language_capabilities.dart# 4-capability language matrix & INR formatting
      market_store.dart                      # Shared ChangeNotifier coordinator
      repositories/                          # Abstract data, auth, seller, order, cart & voice interfaces
      theme/design.dart                      # Theme tokens, spacing/radii, CraftPhoto, shared states
      widgets/voice_sheet.dart               # Voice capture modal with typed fallback
    features/
      buyer/                                 # BuyerHome, ProductTile, ProductDetailPage
      seller/                                # SellerHome, SellerMetricCard
      backend/
        local/                               # Seed data + SharedPreferences/in-memory repositories
        voice/                               # DeviceSpeechService, LocalVoiceAssistant, NoopTTS
```

## Navigation & state management

- `MarketStore` (`ChangeNotifier`) hydrates synchronous initial state from `PreferencesRepository` (`SharedPreferences`) and delegates domain operations to injected repositories.
- `KarigarApp` wraps `MaterialApp` in a `ListenableBuilder` over `store`:
  - `store.experience == null` -> `Welcome`
  - `Experience.buyer` -> `BuyerHome` (Discover / Saved / Profile tabs; pushes `ProductDetailPage`)
  - `Experience.seller` -> `SellerHome` (Home / Orders / Shop tabs)
- `Experience` (mode selection) is strictly decoupled from `SellerShop.approvalStatus` (seller authorization).

## Boundary rules

1. UI features (`features/buyer/`, `features/seller/`) depend only on `core/` and `l10n/`, never on `features/backend/` implementations or on each other.
2. Data persistence and voice engines sit behind interfaces in `core/repositories/`. Replacing local implementations with Supabase or cloud voice APIs requires wiring new implementations into `MarketStore` without rewriting UI screens.
