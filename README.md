<<<<<<< HEAD
# Karigar · कारीगर

Karigar is a Flutter marketplace for Indian artisans. Buyer Mode covers discovery, shops and simulated checkout. Seller Studio covers listings, orders, inventory and voice-assisted actions.
=======
# Bol Dukaan · India’s Handmade Marketplace

Bol Dukaan is a Flutter marketplace for Indian artisans. Buyer Mode covers discovery, shops and simulated checkout. Seller Studio covers listings, orders, inventory and voice-assisted actions.
>>>>>>> origin/main

## Run with karigar-dev

Install [Flutter 3.50.1 or a compatible stable version](https://docs.flutter.dev/install/archive) with Dart 3.14 or later in the Dart 3 series. Add Flutter to your PATH. For Web, install Chrome. For Android, install Android Studio and its SDK tools, then run `flutter doctor --android-licenses`.

Open a terminal in the extracted `karigar` folder and run:

```sh
flutter doctor -v
flutter pub get
```

**Web**

```sh
flutter run -d chrome --dart-define-from-file=.env.dev.json
```

**Android**

Start an Android emulator or connect a USB-debugging-enabled phone. Use the device ID shown by `flutter devices`.

```sh
flutter devices
flutter run -d <android-device-id> --dart-define-from-file=.env.dev.json
```

Run `flutter build apk --debug --dart-define-from-file=.env.dev.json` to create `build/app/outputs/flutter-apk/app-debug.apk`. Flutter generates the Gradle wrapper and machine-local Android settings as needed. The ZIP uses the Android application ID `com.karigar.teammate`, so it installs separately from existing Karigar builds.

<<<<<<< HEAD
The included `.env.dev.json` is a hidden file with the existing `karigar-dev` URL and publishable key. The `SUPABASE_ANON_KEY` field is the name the Flutter app expects for that public key. On the Welcome screen, choose **Use a Karigar account** and sign in with your own test account, or create one if needed. **Continue in demo mode** uses local sample data.
=======
The included `.env.dev.json` is a hidden file with the existing `karigar-dev` URL and publishable key. The `SUPABASE_ANON_KEY` field is the name the Flutter app expects for that public key. When the configured backend is active, sign in with your own test account or choose **Continue in demo mode** on the sign-in screen. Demo mode uses local sample data. On a fresh demo install, the app opens directly to the Buyer Marketplace; tap **Creator Hub** in the bottom bar to open Seller Studio. The Seller Studio’s Explore destination returns to the marketplace.
>>>>>>> origin/main

Running the app needs no Supabase dashboard account, server credentials, release keystore, database migration or fixture script. The included backend scripts are for maintainers. Checkout simulates payment.

## Developer checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
deno test supabase/functions
```

See the [setup guide](docs/SETUP.md) for optional local Supabase development, the [architecture overview](docs/ARCHITECTURE.md) for code navigation, and the [Android testing guide](docs/ANDROID_DEVICE_TESTING.md) for device QA. See [image credits](docs/IMAGE_CREDITS.md) for asset attribution.
<<<<<<< HEAD
=======

## Wireless Android testing (no USB cable)

For native testing directly on an Android phone without a cable, enable **Developer options → Wireless debugging** on the phone, connect the phone and PC to the same Wi-Fi, and run:

```powershell
.\scripts\run_wireless_android.ps1
```

The script guides you through ADB wireless pairing, connects to the phone, and launches Bol Dukaan with hot reload. It uses Wi-Fi rather than Bluetooth; Expo Go is not compatible with this Flutter project. See [wireless Android testing](docs/WIRELESS_ANDROID_TESTING.md) for the full steps and troubleshooting.

## Mobile preview with a QR code (Windows PowerShell)

To preview the redesigned Buyer Marketplace and Seller Studio on a phone, open PowerShell in this folder and run:

```powershell
.\scripts\run_mobile_preview.ps1
```

The launcher builds a debug APK, starts Flutter's web preview on port `8080`, and creates a local QR page at `http://<your-laptop-LAN-IP>:4040/qr`. It opens the QR page on the laptop automatically. Keep the phone and laptop on the same private Wi-Fi network, then scan either code:

- **Web preview** opens the live Flutter web build in the phone browser.
- **Android APK** downloads the native debug build. Install it to test native microphone and speech behaviour.

Press `q` in the Flutter terminal to stop the preview. The QR server is stopped automatically. Use `-SkipApkBuild` to skip rebuilding the APK when you only need the browser preview. See [mobile preview and QR testing](docs/MOBILE_PREVIEW_QR.md) for troubleshooting and the microphone note.
>>>>>>> origin/main
