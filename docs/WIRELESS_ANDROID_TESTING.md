# Wireless Android testing (no USB cable)

Bol Dukaan is a Flutter app. The supported cable-free development workflow is **Android Wireless Debugging + ADB over Wi-Fi**. Expo Go is not a runtime for Flutter projects, and Bluetooth is not suitable for streaming a live Flutter debug session. This workflow uses the phone's Wi-Fi connection and keeps Flutter hot reload available.

## Requirements

- Android 11 or later with **Wireless debugging** in Developer options.
- The phone and development PC connected to the same Wi-Fi network. A phone hotspot can also work if it allows connected devices to communicate.
- Android SDK **Platform-Tools** (`adb.exe`) installed. The script checks `PATH`, `ANDROID_SDK_ROOT`, `ANDROID_HOME`, and the usual Windows SDK folder.
- Flutter installed and available on `PATH`.

## One-time setup on the Vivo phone

1. Keep Developer options enabled.
2. Open **Settings → System management → Developer options → Wireless debugging**. On some Vivo software versions the menu may be named slightly differently; search Settings for “Wireless debugging”.
3. Turn **Wireless debugging** on.
4. Tap **Pair device with pairing code**. Keep this screen open.

## Start a wireless Flutter session

From PowerShell in the extracted `karigar` folder, run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\scripts\run_wireless_android.ps1
```

The script asks for two addresses from the phone:

- **Pairing IP:PORT** from the “Pair device with pairing code” screen. ADB will prompt for the six-digit pairing code.
- **Device IP:PORT** from the main Wireless debugging screen after returning from the pairing page. This port is different from the pairing port.

The script then connects ADB over Wi-Fi, identifies the Android device, and runs `flutter run` with `.env.dev.json` when that file exists. Flutter hot reload works over the wireless connection.

### Optional commands

```powershell
# Pair/connect and verify the phone, but do not launch the app yet
.\scripts\run_wireless_android.ps1 -NoRun

# Supply both addresses without interactive address prompts
.\scripts\run_wireless_android.ps1 -PairingAddress '192.168.1.20:37123' -DeviceAddress '192.168.1.20:40111'
```

The pairing code is still entered when ADB asks for it. Use the current addresses shown by the phone; they can change after Wireless debugging is toggled or the network changes.

## Next time

After a successful pairing, Android remembers the computer. Usually you only need to:

1. Turn Wireless debugging on while both devices are on the same network.
2. Run `adb connect <phone-ip>:<wireless-debugging-port>`.
3. Run `flutter run -d <device-id> --dart-define-from-file=.env.dev.json`.

The script above can also repeat the pairing flow if the connection has been forgotten. To stop the running app, press `q` in the Flutter terminal or use `Ctrl+C`.

## Troubleshooting

- **No `adb.exe`:** Install *Android SDK Platform-Tools* in Android Studio → SDK Manager → SDK Tools, then reopen PowerShell.
- **Pairing failed:** Open “Pair device with pairing code” again and use its new pairing IP:PORT and six-digit code.
- **Connection refused or timeout:** Use the IP:PORT on the main Wireless debugging screen, not the pairing screen. Confirm the phone and PC are on the same Wi-Fi and that Wireless debugging remains enabled.
- **Phone not visible in `flutter devices`:** Run `adb devices -l`. The device state should be `device`, not `unauthorized` or `offline`.
- **Network isolation:** Guest Wi-Fi, office networks, VPNs and some hotspot configurations block device-to-device traffic. Try a private home Wi-Fi network.

## Why not Expo Go or Bluetooth?

This repository uses Flutter (`pubspec.yaml`), not React Native/Expo. Expo Go cannot directly load a Flutter application; changing to Expo would mean rewriting the app and its platform integrations. Bluetooth pairing also does not provide the IP networking and bandwidth needed for Flutter's debug/asset stream. Wireless Debugging is the direct cable-free option for the existing Flutter app.

For a no-install visual check, the separate QR web preview in [MOBILE_PREVIEW_QR.md](MOBILE_PREVIEW_QR.md) remains available. The native wireless ADB route is better for testing Android microphone and speech features.
