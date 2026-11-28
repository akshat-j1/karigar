# Karigar · कारीगर

Karigar is a voice-first social commerce Android application for Indian artisans, creators, and small businesses. It pairs a Pinterest-inspired **Buyer Mode** discovery feed with a voice-first **Seller Studio**. Both modes share data through Supabase when configured and through local repositories in demo mode.

## Toolchain & local setup

Install [Flutter 3.50.1+ (stable)](https://docs.flutter.dev/install) and the Android SDK toolchain. On this workstation, the toolchain is located at `~/Developer/bol-dukaan-toolchain`:

- Flutter SDK: `~/Developer/bol-dukaan-toolchain/flutter` (Dart 3.14.0)
- Android SDK: `~/Developer/bol-dukaan-toolchain/android` (configured in `android/local.properties`)
- JDK: OpenJDK 25.0.1

No API keys or backend credentials are required to run the local demo baseline.

```sh
flutter pub get
flutter run
```

To build the Android debug APK (set `ANDROID_HOME` if not in your global shell environment):

```sh
ANDROID_HOME="$HOME/Developer/bol-dukaan-toolchain/android" flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`. Release builds require external signing in gitignored `android/key.properties` and a dedicated production configuration—see [docs/SETUP.md §7](docs/SETUP.md#7-release-signing--environments-phase-6).

For repeatable connected demo fixtures on `karigar-dev`, see [scripts/demo_karigar_dev.sh](scripts/demo_karigar_dev.sh) and [docs/DEMO_GUIDE.md](docs/DEMO_GUIDE.md).

## Android app identity

The Android application ID and namespace remain `com.boldukaan.bol_dukaan` with the existing debug signing configuration so existing prototype installs keep their local data. Do not alter the application ID without a planned data migration.

## Developer onboarding

Start with [CLAUDE.md](CLAUDE.md), [docs/SETUP.md](docs/SETUP.md), [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/HANDOFF.md](docs/HANDOFF.md) (current status and next step). Phase launch prompts are in `prompts/`.

## Demo & documentation

- [Product overview](docs/PRODUCT_OVERVIEW.md) · [Starter scope](docs/PRODUCT_SPEC.md) · [Demo guide](docs/DEMO_GUIDE.md)
- [Current status](docs/CURRENT_STATUS.md) · [Development progress](docs/DEVELOPMENT_PROGRESS.md) · [Android testing guide](docs/ANDROID_DEVICE_TESTING.md) · [Device test log](docs/DEVICE_TEST_LOG.md)
- [Architecture](docs/ARCHITECTURE.md) · [Data models](docs/DATA_MODELS.md) · [API & repository contracts](docs/API_CONTRACTS.md) · [Localization](docs/LOCALIZATION.md) · [Voice architecture](docs/VOICE_ARCHITECTURE.md)
- [Security](docs/SECURITY.md) · [Implementation plan](docs/IMPLEMENTATION_PLAN.md) · [Baseline validation](docs/BASELINE_VALIDATION.md)
- [Image credits](docs/IMAGE_CREDITS.md)

See [Supabase setup](docs/SETUP.md#4-supabase-phase-1) for email sign-in, shared shops, listings and orders. Checkout simulates payment in both modes. Voice intent responses use the local assistant, and speech capture uses Android's device recognition when available, with a typed command fallback.

## Verification

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```
