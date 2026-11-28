# Localization

## Implementation

- **Resources**: English (`lib/l10n/app_en.arb`), Hindi (`lib/l10n/app_hi.arb`), and Marathi Beta (`lib/l10n/app_mr.arb` — **needs native-speaker review**), configured by `l10n.yaml` to generate `lib/l10n/app_localizations.dart`.
- **Material & Cupertino delegates**: Because the app uses `package:material_ui/material_ui.dart`, `KarigarApp` registers:
  ```dart
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ]
  ```
- **Supported & fallback locales**: `LanguageCapabilities.supportedUiLocales` exposes `en`, `hi`, and `mr`. `LanguageCapabilities.resolveSupportedLocale` falls back safely to `Locale('en')` for unknown or null codes.
- **Persistence**: Language selection persists as explicit `'language_code'` (`'en'`, `'hi'`, `'mr'`) in `SharedPreferences` (automatically migrating legacy `'hindi'` boolean preferences) and in `profiles.preferred_language` (`check (preferred_language in ('en', 'hi', 'mr'))`) across Buyer Mode and Seller Studio.
- **Formatting**: `rupees(amount, languageCode: ...)` formats INR amounts with `intl` Indian digit grouping (`₹1,24,900`) and tabular Latin digits.

## Four-capability matrix & Bol Dukaan registry alignment

`LanguageCapabilities` (`lib/src/core/localization/language_capabilities.dart`) mirrors Bol Dukaan's central `LOCALE_REGISTRY` (`bcp47Tag`, `ScriptFamily`, `isFeatureFlagged`, `isBeta`) while tracking Karigar's four capabilities independently and disabling unverified voice entry points in UI (`supportsVoiceCapture`, `supportsAiAssistant`, `supportsTextToSpeech`):

| Language | Code | BCP-47 | Script | UI (Flutter ARB) | Speech-to-Text | AI Response | Text-to-Speech |
| --- | --- | --- | --- | --- | --- | --- | --- |
| English | `en` | `en-IN` | Latin | Implemented | Device adapter and mocked Sarvam contract verified | Deterministic fixtures and mocked Groq verified | Sarvam adapter wired, live playback pending |
| Hindi (हिन्दी) | `hi` | `hi-IN` | Devanagari | Implemented | Device adapter and mocked Sarvam contract verified | Hindi correction verified with fakes | Sarvam adapter wired, live playback pending |
| Hinglish | — | Auto-detected | Devanagari and Latin | Uses English or Hindi UI | Sarvam codemix request verified with a mock | Mixed-language intent and number fixtures passed | Live pronunciation pending |
| Marathi (मराठी) | `mr` | `mr-IN` | Devanagari | Beta (`app_mr.arb`, **needs native-speaker review**) | Planned (disabled in UI until verified) | Planned | Unavailable (disabled until verified) |
| `kn`, `ta`, `te`, `bn`, `gu`, `ml` | `kn`..`ml` | `*-IN` | Native Indic | Planned | Planned | Planned | Planned |

Marathi (`mr`) is selectable in the language switcher (`isBeta: true`, **needs native-speaker review**) while keeping microphone voice capture and TTS disabled until real Marathi STT/AI/TTS flows are verified. Other candidate Indic languages remain `Planned`.
