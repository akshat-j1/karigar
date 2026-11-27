# Baseline Validation

## Environment & toolchain

- **Flutter**: `3.50.1` (`stable`) at `/Users/akshatjain/Developer/bol-dukaan-toolchain/flutter`
- **Dart**: `3.14.0`
- **Android SDK**: `/Users/akshatjain/Developer/bol-dukaan-toolchain/android` (configured in `android/local.properties`; pass `ANDROID_HOME` when running `flutter doctor` or CLI builds)
- **JDK**: OpenJDK `25.0.1` (Temurin-25.0.1+8)

## Automated checks

- `dart format --output=none --set-exit-if-changed lib test`: Passed (0 changes required).
- `flutter analyze`: Passed (`No issues found!`).
- `flutter test`: Passed (`11` tests across `test/starter_test.dart`, `test/contracts_and_repositories_test.dart`, and `test/baseline_ui_test.dart`):
  - End-to-end starter smoke test: Welcome -> Buyer Mode -> Product Detail -> Demo Checkout -> Seller Studio -> Hindi switch -> Typed Hindi order query -> `MarketStore` restart persistence.
  - Localization capability matrix & safe fallback (`ta`/`null` -> `en`), Indian-grouped INR formatting (`en` and `hi`).
  - Independent seller approval and product moderation gate (`Product.isOfferedForSale`, `LocalCatalogRepository`).
  - `Cart` math, `Order`/`OrderItem` JSON serialization, and backward-compatible `LocalOrderRepository` hydration including malformed-entry resilience.
  - `LocalVoiceAssistant` normalization, Hindi/English intent parsing, validation, and `isSimulated` flag.
  - Invalid persisted mode fallback to `Welcome`, buyer save/search/category persistence, checkout failure error display, and `VoiceSheet` microphone failure fallback to typed commands.
- `flutter build apk --debug`: Passed (`assembleDebug` completed in `24.1s`, output `build/app/outputs/flutter-apk/app-debug.apk`, 156 MB).

## Device & hardware limitations

- `adb devices` reported **no attached Android devices or emulators**.
- On-device `speech_to_text` microphone recognition, runtime `RECORD_AUDIO` permission prompts, and Hindi/English system speech packs remain unverified on physical Android hardware or an emulator.
