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
- **Formatting**: `rupees(amount, languageCode: ...)` formats INR amounts with `intl` Indian digit grouping (`₹1,24,900`). Order dates use `DateFormat.yMd` / `MaterialLocalizations.formatShortDate`.

## Four-capability language matrix (`LanguageCapabilities`)

UI translation, speech recognition, AI intent responses, and spoken TTS are tracked independently in `lib/src/core/localization/language_capabilities.dart`:

| Language | Code | UI (`AppLocalizations`) | Speech-to-Text | AI Response | Text-to-Speech |
| --- | --- | --- | --- | --- | --- |
| English | `en` | Implemented | Implemented (device) | Mocked (regex) | Unavailable |
| Hindi (हिन्दी) | `hi` | Implemented | Implemented (device) | Mocked (regex) | Unavailable |
| Marathi (`mr`), Kannada (`kn`), Tamil (`ta`), Telugu (`te`), Bengali (`bn`), Gujarati (`gu`), Malayalam (`ml`) | `mr`..`ml` | Planned | Planned | Planned | Planned |

Device speech-to-text for `en` and `hi` still depends on Android system speech recognition availability and installed offline/online language packs.
