# Localization

## Implementation

- **Resources**: English (`lib/l10n/app_en.arb`) and Hindi (`lib/l10n/app_hi.arb`), configured by `l10n.yaml` to generate `lib/l10n/app_localizations.dart`.
- **Material & Cupertino delegates**: Because the app uses `package:material_ui/material_ui.dart`, `KarigarApp` registers:
  ```dart
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ]
  ```
- **Supported & fallback locales**: `LanguageCapabilities.supportedUiLocales` exposes `en` and `hi`. `LanguageCapabilities.resolveSupportedLocale` falls back safely to `Locale('en')` for unknown or null codes.
- **Persistence**: Language selection persists in `SharedPreferences` (`'hindi'` boolean) and restores on restart across both Buyer Mode and Seller Studio.
- **Formatting**: `rupees(amount, languageCode: ...)` formats INR amounts with `intl` Indian digit grouping (`₹1,24,900`) and tabular Latin digits.

## Four-capability matrix & Bol Dukaan registry alignment

`LanguageCapabilities` (`lib/src/core/localization/language_capabilities.dart`) mirrors Bol Dukaan's central `LOCALE_REGISTRY` (`bcp47Tag`, `ScriptFamily`, `isFeatureFlagged`, `isBeta`) while tracking Karigar's four capabilities independently:

| Language | Code | BCP-47 | Script | UI (Flutter ARB) | Speech-to-Text | AI Response | Text-to-Speech |
| --- | --- | --- | --- | --- | --- | --- | --- |
| English | `en` | `en-IN` | Latin | Implemented | Implemented (device) | Mocked (local) | Unavailable |
| Hindi (हिन्दी) | `hi` | `hi-IN` | Devanagari | Implemented | Implemented (device) | Mocked (local) | Unavailable |
| Marathi (मराठी) | `mr` | `mr-IN` | Devanagari | Planned (`isBeta: true` in registry) | Planned (Sarvam `mr-IN` on web) | Planned | Planned (Azure `mr-IN-AarohiNeural` on web) |
| `kn`, `ta`, `te`, `bn`, `gu`, `ml` | `kn`..`ml` | `*-IN` | Native Indic | Planned | Planned | Planned | Planned |

Marathi (`mr`) is prepared in the registry (`isFeatureFlagged: true`, `isBeta: true`) based on Bol Dukaan's Stage 1/2 rollout, but remains excluded from `uiSelectable` until `lib/l10n/app_mr.arb` and native linguistic review are completed.
