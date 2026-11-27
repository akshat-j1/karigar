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
      contracts/                             # Immutable typed domain models, voice, photo quality & guardrails
      localization/language_capabilities.dart# 4-capability language matrix, script registry & INR formatting
      market_store.dart                      # Shared ChangeNotifier coordinator
      repositories/                          # Abstract data, auth, seller, order, cart & voice interfaces
      theme/design.dart                      # Theme tokens, spacing/radii, CraftPhoto, shared states
      widgets/voice_sheet.dart               # Voice capture modal with manual escalation & typed fallback
    features/
      buyer/                                 # BuyerHome, ProductTile, ProductDetailPage
      seller/                                # SellerHome, SellerMetricCard
      backend/
        local/                               # Seed data + SharedPreferences/in-memory repositories
        voice/                               # DeviceSpeechService, LocalVoiceAssistant, WisprStub, NoopTTS
```

## Reuse strategy vs. native mobile adapters (from `bol-dukaan`)

- **Reusable server-side via authenticated APIs**:
  - Next.js / Supabase route contracts (`/api/voice/transcribe`, `/api/voice/interpret`, `/api/actions/execute`, `/api/voice/speak`, `/api/checkout`, `/api/products`), Supabase PostgreSQL schema (`0001`–`0007`), RLS policies, `supported_locales` table, HMAC-signed single-use `pending_actions`, and server-side spoken number reconciliation (`src/lib/voice/numbers/`).
- **Cannot be reused directly (requires native Flutter/Android adapters)**:
  - Browser `MediaRecorder` WebM/Opus recording, Web `AudioContext` + `AnalyserNode` RMS VAD, `window.SpeechRecognition`, browser `SpeechSynthesis`, HTML `<canvas>` pixel extraction, and Next.js cookie SSR middleware (`src/proxy.ts`).
  - Karigar uses native Android contracts (`SpeechCaptureService`, `AudioTranscriptionService`, `TextToSpeechService`, and platform-agnostic `PhotoQualityReport`) so mobile capture, camera framing, and audio playback remain native.

## Navigation & boundary rules

1. UI features (`features/buyer/`, `features/seller/`) depend only on `core/` and `l10n/`, never on `features/backend/` implementations or on each other.
2. `Experience` (Buyer/Seller mode preference) is strictly decoupled from `SellerShop.approvalStatus` (seller authorization).
3. Business mutations via voice or checkout must flow through validated server transactions / confirmation tokens once backend sync is wired.
