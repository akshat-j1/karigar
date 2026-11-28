# Physical Android Phone Testing Guide (Beginner-Friendly)

Use this step-by-step guide on `phase-6-device-testing` to install and test **Karigar** on a real Android phone connected to the existing **`karigar-dev`** backend (`qbascxzkjnnkxfmksliz`).

> **Scope note:** This document explains **HOW** to run each hardware test. Record your actual pass/fail observations and device specs in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md).

---

## 1. What You Need Before Starting

- **Hardware:** At least **1 Android phone** (Android 9+ recommended; **2 Android phones** are optional for side-by-side Seller + Admin/Buyer testing) and a **USB data cable** (make sure it transfers data, not charge-only).
- **Computer:** This Mac with the already-installed toolchain in `~/Developer/bol-dukaan-toolchain`:
  - Flutter `3.50.1` (`~/Developer/bol-dukaan-toolchain/flutter/bin/flutter`)
  - Android SDK (`~/Developer/bol-dukaan-toolchain/android`) and `adb` (`~/Developer/bol-dukaan-toolchain/android/platform-tools/adb`)
- **Configuration file:** `.env.dev.json` in the repo root (`/Users/akshatjain/Documents/karigar/.env.dev.json`).
  - It points ONLY to the development project **`karigar-dev`** (`https://qbascxzkjnnkxfmksliz.supabase.co`).
  - It is gitignored — **never commit `.env.dev.json`** or share keys in screenshots.
- **No release keystore needed:** During hardware QA we install the **debug APK** (`flutter run` / `flutter build apk --debug`). The external `android/key.properties` keystore is only needed later for final Store release builds ([SETUP.md §7](SETUP.md#L147)).

> **Language tip on the phone:** Before testing offline device voice recognition, install **English (India)** and **Hindi (India)** offline speech packs on the Android phone: **Settings -> System -> Languages -> Voice / Speech Services by Google -> Offline speech recognition**.

---

## 2. Enable Developer Options & USB Debugging on Your Phone

1. Open **Settings -> About phone** (on Xiaomi/Samsung/OnePlus this may be under **About device -> Software information**).
2. Find **Build number** (or **MIUI/HyperOS version**) and tap it **7 times** until you see *"You are now a developer!"* (enter your phone PIN if asked).
3. Go back to **Settings -> System -> Developer options** (or **Additional settings -> Developer options**).
4. Turn **ON** **USB debugging**.
   - *(On Xiaomi/POCO phones, if APK install is later blocked, also enable **"Install via USB"** and **"USB debugging (Security settings)"** inside Developer options.)*

---

## 3. Connect the Phone & Verify `adb` / `flutter`

1. Plug the Android phone into the Mac using your USB data cable.
2. Unlock the phone screen. When **"Allow USB debugging?"** pops up, check **"Always allow from this computer"** and tap **Allow**.
3. Open **Terminal** on the Mac inside `/Users/akshatjain/Documents/karigar` and verify your phone shows up as `device` (not `unauthorized` or `offline`):

```sh
cd /Users/akshatjain/Documents/karigar
~/Developer/bol-dukaan-toolchain/android/platform-tools/adb devices
~/Developer/bol-dukaan-toolchain/flutter/bin/flutter devices
```

Expected output: your phone model/serial appears under both commands. If `adb` prints `unauthorized`, unplug/replug the cable and accept the phone prompt.

---

## 4. Seed Clean Demo Accounts & Install Karigar (`karigar-dev`)

### Optional (recommended): Seed ready-made demo accounts on `karigar-dev`

Run the dev demo script using a temporary password of your choice (8+ chars, never committed):

```sh
./scripts/demo_karigar_dev.sh seed
```

This creates labeled accounts ending in `@demo.karigar.example.com` (see [DEMO_GUIDE.md](DEMO_GUIDE.md) for the exact emails):
- `demo-seller-fresh@demo.karigar.example.com` (empty artisan account for onboarding)
- `demo-admin@demo.karigar.example.com` (pre-marked `is_admin = true` reviewer)
- `demo-buyer@demo.karigar.example.com` (buyer account)
- Plus pre-seeded `Sample Studio — Meera Terracotta` and `Sample Studio — Loom & Dye Collective`.

### Option A — Build and run attached (`flutter run`)

```sh
ANDROID_HOME="$HOME/Developer/bol-dukaan-toolchain/android" \
  ~/Developer/bol-dukaan-toolchain/flutter/bin/flutter run --dart-define-from-file=.env.dev.json
```

Keep this terminal open while testing (`r` hot-reloads, `R` hot-restarts, **`q` quits**).

### Option B — Install standalone Debug APK (stays usable unplugged)

```sh
ANDROID_HOME="$HOME/Developer/bol-dukaan-toolchain/android" \
  ~/Developer/bol-dukaan-toolchain/flutter/bin/flutter build apk --debug --dart-define-from-file=.env.dev.json

~/Developer/bol-dukaan-toolchain/android/platform-tools/adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

### How to Stop & Cold-Restart the App

- **If running via `flutter run`:** Press **`q`** in Terminal to stop, then tap the **Karigar** app icon on the phone (or swipe Karigar away from the Android recent-apps switcher and reopen it to test cold-start persistence).
- **Via ADB:**
  ```sh
  ~/Developer/bol-dukaan-toolchain/android/platform-tools/adb shell am force-stop com.boldukaan.bol_dukaan
  ~/Developer/bol-dukaan-toolchain/android/platform-tools/adb shell monkey -p com.boldukaan.bol_dukaan -c android.intent.category.LAUNCHER 1
  ```

---

## 5. Step-by-Step Phone Verification Scenarios

Check off each step on the phone (using **1 phone** by signing out between roles, or **2 phones** side-by-side if available) and record results in [DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md).

### A. Cold Start, Language Persistence & Email Auth
1. Uninstall previous install if testing clean install (`adb uninstall com.boldukaan.bol_dukaan`), reinstall `app-debug.apk`, and time cold start to the Welcome screen.
2. Switch language (`English` -> `हिन्दी`), force-stop and reopen the app: confirm **हिन्दी** remains selected.
3. Choose **Sign in / Create account** (`Use a Karigar account`): create a new test email or sign in as `demo-seller-fresh@demo.karigar.example.com`. Verify authenticated session persists across an app restart.

### B. Seller Studio Voice Commands (Hindi/Hinglish), Sarvam STT, Groq & TTS Audio
1. Switch to **Seller Studio** (`स्टूडियो खोलें`).
2. Tap the **Studio Mic** (`स्टूडियो से पूछें`) and **Allow** the Android microphone permission when prompted.
3. **Hindi voice shop creation:** Speak **`"मेरी दुकान बनाओ नाम कला कुंभ"`**.
   - Check that recorded WAV uploads via `voice-transcribe` (**Sarvam `saaras:v4`**), triggers a single clarification question (**Groq** asks artisan name), then speak `"मीरा कुम्हार"`.
   - Confirm parsed details on the bilingual confirmation card and tap **पुष्टि करके सहेजें** (`actions-execute`).
4. **Spoken reply (TTS) check (where enabled):** If spoken replies are toggled on in Seller Studio (`en`/`hi`), listen on the phone speaker (`bulbul:v3`) and confirm the app does not pick up its own speaker output into a new mic turn. Confirm switching language to **`मराठी`** cleanly disables/hides the mic button (`Beta UI`).
5. **Inline correction check:** Say **`"नया उत्पाद जोड़ो मिट्टी का दीया"`**, step through prompts (or type details), and test price correction (`"नहीं, बीस नहीं, पच्चीस रुपये"`), verifying the confirmation card updates cleanly before saving.

### C. Physical Camera Capture & Draft Photo Upload
1. Still in Seller Studio, open a **Pending review** listing card -> **Add photo** (`फोटो जोड़ें`).
2. Test **Take photo / Camera**: capture a poorly lit or blurry shot first to inspect photo coaching guidance, then take a clear craft photo.
3. Also verify **Gallery** picker fallback works.
4. Confirm upload succeeds (compressed JPEG `<= 512 KiB` stored privately in `product-media`).

### D. Seller Onboarding & Independent Admin Approval
1. In Seller Studio -> **Shop** (`दुकान`), submit shop verification (City `Jaipur`, Craft `Pottery`) -> confirm status shows **Pending verification**.
2. Create a product (e.g., `Terracotta Diya`, ₹450, stock `3`) -> confirm status shows **Pending review** (`समीक्षा बाकी`).
3. **One-phone workflow:** Sign out (`Profile -> Sign out`) and sign in as **`demo-admin@demo.karigar.example.com`**. *(Two-phone workflow: open Phone 2 already signed in as `demo-admin@demo.karigar.example.com`.)*
4. Open **Seller Studio -> Shop -> Admin review**:
   - In **Seller queue**, approve only the new shop.
   - Before approving the product, switch to a Buyer session briefly (or Phone 2) to verify the unapproved product is **hidden** from Buyer Mode.
   - Return to **Product queue** and approve the product (leave `"Sample Craft — Painted Kulhad Set (Pending Review)"` unapproved).

### E. Buyer Mode Discovery, Multi-Shop Checkout & Seller Order Query
1. Sign in as **`demo-buyer@demo.karigar.example.com`** and open **Buyer Mode**.
2. Search for the newly approved craft and open an artisan shop (`Visit shop`); test **Follow** toggle and **Following** feed filter.
3. Add crafts from **two different shops** (for example, your newly approved shop item + `Sample Craft — Kota Doria Handloom Stole`), verify the top Cart badge count increments (`1` -> `2`), open **Cart**, inspect separate per-shop order sections and **"Demo checkout — no real payment collected"**, and tap **Place demo orders**.
4. Open **Profile -> Order history** -> tap the receipt to confirm both simulated orders persisted cleanly.
5. Sign back in as the **Seller account**, tap Studio Mic (or typed sheet), and say **`"आज कितने ऑर्डर आए?"`**. Confirm the Studio answers with the updated order count and open **Orders** to inspect the order line and reduced stock.

### F. Denied Permissions, Offline & Error Fallbacks
1. **Microphone denied:** Deny Android mic permission twice ("Don't allow") so OS stops prompting; tap Studio Mic and verify Karigar keeps the **Type instead** sheet usable without crashing, and verify Settings app permission recovery restores the mic afterward.
2. **Offline / Airplane mode:** Enable **Airplane Mode** on the phone while browsing or checking out: verify localized network error banners with **Retry** appear (no silent freeze or duplicate order), and verify **Continue in demo mode** (`डेमो डेटा` badge) still loads sample crafts offline. Turn Wi-Fi/mobile data back on and verify recovery.

### G. Accessibility, Text Scaling & Real-Device Performance
1. Turn on **Settings -> Accessibility -> Display size and text -> Font size** to **Largest (`1.3x`–`2.0x`)** and test Buyer home, Cart, Detail, and Seller Studio for clipped text or overlapping buttons.
2. Enable **Remove animations** (`Developer options` / Accessibility) and verify reduced-motion navigation works cleanly.
3. Turn on **TalkBack**, swipe through Buyer cards, **Add to cart**, Cart checkout button, and Seller Studio mic, checking meaningful spoken labels and comfortable tap sizes (`>= 48dp`).
4. Scroll a full discovery feed and carousel on the phone; note any visible frame jank, camera memory lag, or thermal sluggishness. *(Optional deep check: `flutter run --profile --dart-define-from-file=.env.dev.json`.)*

---

## 6. How to Capture Logs & File Bugfixes

### Collect Android & Flutter Logs When an Error Happens
Keep a separate Terminal window running filtered logs while reproducing a bug:

```sh
~/Developer/bol-dukaan-toolchain/android/platform-tools/adb logcat -c
~/Developer/bol-dukaan-toolchain/android/platform-tools/adb logcat flutter:V AndroidRuntime:E *:S | tee /tmp/karigar-device-log.txt
```

Record the exact reproduction steps, screenshot/screen recording, and log snippet (never paste auth JWTs, `.env.dev.json`, or passwords into issues).

### Record Results & Fix Any Bugs Cleanly
1. Fill out your phone model, Android OS version, **Pass/Fail**, and notes in **[DEVICE_TEST_LOG.md](DEVICE_TEST_LOG.md)** (staying on branch `phase-6-device-testing` for device test results).
2. If you fix code bugs discovered on the phone, branch from `phase-6-device-testing` or open a focused fix branch, add a regression test, verify with `flutter analyze && flutter test`, and push for review before merging to `main`.

---

## 7. Clean Up Demo Data Safely After Testing

Remove ONLY synthetic `@demo.karigar.example.com` fixtures on `karigar-dev` (real developer data is untouched):

```sh
./scripts/demo_karigar_dev.sh reset
./scripts/demo_karigar_dev.sh status
```

Expected status output after cleanup: `0 demo_users | 0 demo_shops | 0 demo_products | 0 demo_orders`.
