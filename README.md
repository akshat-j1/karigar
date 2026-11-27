# Karigar · कारीगर

A Flutter Android starter for a voice-first artisan marketplace. Browse a photo-led buyer feed, place a demo order, then see it in the separate Seller Studio. English and Hindi are available in both experiences.

## Run locally

Install [Flutter 3.50 stable or newer](https://docs.flutter.dev/install) and the [Android toolchain](https://docs.flutter.dev/platform-integration/android/setup). The starter uses local data and requires no API keys.

```sh
flutter pub get
flutter run
```

Connect an Android device or start an emulator before running. Use `flutter build apk --debug` to generate `build/app/outputs/flutter-apk/app-debug.apk`. Add `--target-platform android-arm64` to build only the ARM64 Flutter engine.

## Android app identity

The Android application ID is `com.boldukaan.bol_dukaan`. Keeping it and the same signing key lets Android update a compatible existing install and retain its local data. For a separate future app, consider `com.akshatjain.karigar` and plan any data migration before changing the ID.

## Try the demo

See the [walkthrough](docs/DEMO_GUIDE.md), [architecture](docs/ARCHITECTURE.md), [starter scope](docs/PRODUCT_SPEC.md) and [photo credits](docs/IMAGE_CREDITS.md).

The checkout is simulated. The catalog, preferences and orders are local. The microphone uses Android's speech recognition when available and also accepts typed commands. Authentication, seller onboarding, listing submission, moderation, and production integrations are future milestones.

## Verification

```sh
flutter analyze
flutter test
```
