# Mobile preview and QR endpoint

The QR helper makes Karigar easy to open on a separate Android phone during development. It is a development-only local network service, not a public deployment.

## Windows PowerShell quick start

Run from the extracted `karigar` project directory:

```powershell
.\scripts\run_mobile_preview.ps1
```

The launcher:

1. Resolves Flutter packages.
2. Builds `build/app/outputs/flutter-apk/app-debug.apk` with `.env.dev.json` when that file exists.
3. Starts the QR service on port `4040`.
4. Starts Flutter's web-server device on port `8080`, bound to `0.0.0.0` so another device on the same LAN can reach it.
5. Opens the QR page on the laptop.

The local endpoint exposes:

| Endpoint | Purpose |
| --- | --- |
| `/qr` | HTML page containing the web-preview QR and, when built, the Android APK QR |
| `/qr/web.svg` | QR image pointing to the Flutter web preview |
| `/qr/apk.svg` | QR image pointing to the debug APK download |
| `/app-debug.apk` | Downloads the debug APK |
| `/health` | Small JSON health response |

The launcher prints the detected laptop IP and both links. Scan the QR shown on the laptop using the Android phone camera or a QR scanner. Both devices must be connected to the same private Wi-Fi network. Allow Windows Defender Firewall access on **Private networks** if prompted.

### Useful commands

```powershell
# Skip APK rebuild; use the existing APK if present and start the web preview
.\scripts\run_mobile_preview.ps1 -SkipApkBuild

# Change ports if 8080 or 4040 is already in use
.\scripts\run_mobile_preview.ps1 -WebPort 8090 -QrPort 4041
```

The QR server needs Python 3 and the small `qrcode` package. The launcher installs it for the current user when missing. To install it manually:

```powershell
python -m pip install -r .\scripts\requirements-mobile-preview.txt
```

## Which QR should I use?

- Use **Web preview** for quick layout, navigation and responsive UI checks. Flutter hot reload remains active in the terminal.
- Use **Android APK** for the full native experience, especially microphone permission, Android speech recognition, camera capture and voice workflows. On the phone, allow installation from the browser when Android asks, then open **Karigar**.

Android Chrome may block microphone access when the web preview is opened using a laptop's private `http://192.168...` address (`!window.isSecureContext`). Karigar detects this insecure context, displays **"Open the HTTPS link or use the Android app. You can also type below."**, and keeps typed/Wispr Flow dictation available. Use the HTTPS Render link or the APK QR for live mic voice testing.

## Network and security notes

- Do not use this QR service on public Wi-Fi or expose its ports to the internet. It is intentionally unauthenticated and serves the local development APK.
- A VPN, guest Wi-Fi isolation, corporate firewall or separate Wi-Fi bands can prevent the phone from reaching the laptop. Use the same trusted network and check the laptop's active IPv4 address.
- The URL is generated from the current active network adapter. If the wrong adapter is selected, use `Get-NetIPConfiguration` to inspect the active Wi-Fi IPv4 address and rerun from that network.
- Stop the preview by pressing `q` in the Flutter terminal. The PowerShell launcher then stops the QR helper too.

For native device QA beyond the visual redesign, follow [Android device testing](ANDROID_DEVICE_TESTING.md).
