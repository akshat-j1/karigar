# Baseline Validation

## Environment & toolchain

- **Flutter**: `3.50.1` (`stable`) at `/Users/akshatjain/Developer/bol-dukaan-toolchain/flutter`
- **Dart**: `3.14.0`
- **Android SDK**: `/Users/akshatjain/Developer/bol-dukaan-toolchain/android` (Android SDK `36.0.0`, configured in `android/local.properties`)
- **JDK**: OpenJDK `25.0.1` (Temurin-25.0.1+8)

## Automated checks

- `dart format --output=none --set-exit-if-changed lib test`: Passed (46 files checked, 0 changes required).
- `flutter analyze`: Passed (`No issues found!`).
- `flutter test`: Passed (`17` tests across 4 test files):
  - `test/starter_test.dart`: End-to-end Welcome -> Buyer Mode -> Product Detail -> Demo Checkout -> Seller Studio -> Hindi switch -> Typed Hindi order query -> restart persistence.
  - `test/contracts_and_repositories_test.dart` (5 tests): `LanguageCapabilities` fallback, 4-capability separation, INR formatting, seller/product moderation gate, `Cart`/`Order` math & `LocalOrderRepository` backward-compatible JSON serialization, and `LocalVoiceAssistant` normalization/intent tests.
  - `test/baseline_ui_test.dart` (4 tests): Invalid persisted mode fallback, buyer search/filter/saved persistence, checkout storage error handling, and `VoiceSheet` microphone failure fallback to typed commands.
  - `test/voice_and_localization_contracts_test.dart` (6 tests): `VoiceSessionConfig` opt-in defaults, `SpokenAmountGuardrail` bounds & confirmation gate, `LocalVoiceAssistant` confirmation flow for mutating intents, `WisprSpeechServiceStub` unconfigured behavior, `PhotoQualityReport` thresholds, and Marathi Beta registry metadata.
- `flutter build apk --debug`: Passed (`build/app/outputs/flutter-apk/app-debug.apk`).

## Device & hardware limitations

- `adb devices` reported **no attached Android devices or emulators**.
- Physical Android microphone capture (`DeviceSpeechService`), runtime `RECORD_AUDIO` permission prompts, and Hindi/English system speech packs remain unverified on hardware.
