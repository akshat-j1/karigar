# Baseline Validation

## Windows and VS Code audit · 2026-11-28

- The onboarding kit is at the repository root. Git contains baseline commit `20c9f90`, and the phase branch is `phase-1-backend-auth`.
- Flutter 3.50.1 stable and Dart 3.14.0 match `pubspec.yaml`. Android Doctor is green with SDK and build-tools 36.1.0 and JDK 25. The Android command-line tools were installed and all Android SDK licenses were accepted. The Windows desktop build toolchain warning is outside the Android target.
- VS Code's Dart extension points to the verified Flutter SDK. The Flutter and ADB directories were added to the Windows user PATH for new terminals after restarting VS Code.
- `flutter pub get` passed and resolved `material_ui` 1.11.1, which the app imports directly. `dart format --output=none --set-exit-if-changed lib test` passed with 46 files checked and zero changes. `flutter analyze --no-pub` reported no issues. `flutter test --no-pub` passed all 17 tests.
- `flutter build apk --debug --no-pub` passed and generated `build/app/outputs/flutter-apk/app-debug.apk`. The first build installed Android platforms 35 and 36, NDK `28.2.13676358`, and CMake `3.22.1`.
- `adb devices -l` listed no Android devices. Installation, the physical demo walkthrough, microphone capture and the Hindi/English speech packs await a connected phone.
- Seller Studio is tied to the demo shop name. `Order` already stores `shopId`, while Seller Studio still matches orders by `shopName`. Catalog, orders, cart and auth have synchronous reads plus async operations. Seller shop reads are async.
- Seller Studio skips order lines whose products are missing from the current public catalog. This would hide past orders for archived or sold-out items. Phase 1 should render those lines from the order item snapshot.
- The local voice assistant requires confirmation for recognized mutating intents and simulates the result. Android declares microphone and internet permissions and the speech-service query. Release builds still use debug signing.
- English and Hindi ARBs have the same 64 message keys. Welcome uses ARB strings. The app title fallback and some demo data remain inline. A credential-pattern scan of source and assets and Git history returned no matches.
- Claude Code could not reach its configured endpoint. The audit checks and documentation edits were completed directly in the VS Code workspace.

## Previous macOS baseline

### Environment & toolchain

- **Flutter**: `3.50.1` (`stable`) at `/Users/akshatjain/Developer/bol-dukaan-toolchain/flutter`
- **Dart**: `3.14.0`
- **Android SDK**: `/Users/akshatjain/Developer/bol-dukaan-toolchain/android` (Android SDK `36.0.0`, configured in `android/local.properties`)
- **JDK**: OpenJDK `25.0.1` (Temurin-25.0.1+8)

### Automated checks

- `dart format --output=none --set-exit-if-changed lib test`: Passed (46 files checked, 0 changes required).
- `flutter analyze`: Passed (`No issues found!`).
- `flutter test`: Passed (`17` tests across 4 test files):
  - `test/starter_test.dart`: End-to-end Welcome -> Buyer Mode -> Product Detail -> Demo Checkout -> Seller Studio -> Hindi switch -> Typed Hindi order query -> restart persistence.
  - `test/contracts_and_repositories_test.dart` (5 tests): `LanguageCapabilities` fallback, 4-capability separation, INR formatting, seller/product moderation gate, `Cart`/`Order` math & `LocalOrderRepository` backward-compatible JSON serialization, and `LocalVoiceAssistant` normalization/intent tests.
  - `test/baseline_ui_test.dart` (4 tests): Invalid persisted mode fallback, buyer search/filter/saved persistence, checkout storage error handling, and `VoiceSheet` microphone failure fallback to typed commands.
  - `test/voice_and_localization_contracts_test.dart` (6 tests): `VoiceSessionConfig` opt-in defaults, `SpokenAmountGuardrail` bounds & confirmation gate, `LocalVoiceAssistant` confirmation flow for mutating intents, `WisprSpeechServiceStub` unconfigured behavior, `PhotoQualityReport` thresholds, and Marathi Beta registry metadata.
- `flutter build apk --debug`: Passed (`build/app/outputs/flutter-apk/app-debug.apk`).

### Device & hardware limitations

- `adb devices` reported **no attached Android devices or emulators**.
- Physical Android microphone capture (`DeviceSpeechService`), runtime `RECORD_AUDIO` permission prompts, and Hindi/English system speech packs remain unverified on hardware.
