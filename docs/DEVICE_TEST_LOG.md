# Device Test & Verification Log

Honest record of verification executed to date and physical Android device runs still required before hackathon demo or store sign-off. Follow [ANDROID_DEVICE_TESTING.md](ANDROID_DEVICE_TESTING.md) for step-by-step phone instructions. **Do not mark physical-device tests as passed without running them on real Android hardware.**

## 1. Physical Android Phone Test Checklist (All Items Pending Hardware)

No physical Android phone (`adb devices` = 0 connected) or local emulator was attached during Phase 6 development, so every physical-hardware check below remains **Pending**:

| # | Check Area | Physical Phone Procedure | Device 1 Status | Device 2 Status | Notes |
| --- | --- | --- | --- | --- | --- |
| 1 | Clean APK installation & cold start | Uninstall prior build if needed (`adb uninstall com.karigar.teammate`), install APK cleanly (`adb install -r build/app/outputs/flutter-apk/app-debug.apk`), measure cold start to first interactive Welcome/Buyer screen, relaunch and verify language/mode retention | **Pending** | **Pending** | Uses `applicationId = "com.karigar.teammate"` in this export; debug/QA APKs must never be distributed as prod. |
| 2 | Microphone permissions & recovery | Tap Studio mic, deny Android `RECORD_AUDIO` permission once and permanently; confirm localized typed fallback remains usable and app settings prompt recovers mic capture cleanly once enabled | **Pending** | **Pending** | Runtime denial recovery mocked cleanly in `test/phase_six_s3_and_fallbacks_test.dart`; OS dialog requires real Android hardware. |
| 3 | Hindi / Hinglish speech recognition | Install offline EN + HI Google Speech packs, test `DeviceSpeechService` live microphone recognition for Hindi & Hinglish phrases (`"आज कितने ऑर्डर आए?"`, `"मिट्टी के दीये 250 रुपये"`) in a quiet and moderately noisy room | **Pending** | **Pending** | Offline handset acoustic model varies by device mic and Google Speech pack version. |
| 4 | Sarvam STT & TTS playback | Record real Hindi voice audio on signed-in `karigar-dev` build -> verify WAV upload (`voice-transcribe` / `saaras:v4`) transcript -> enable spoken replies on `en`/`hi` and verify phone speaker playback (`bulbul:v3`) mutes mic capture (`Echo` prevention) while `mr` stays cleanly disabled | **Pending** | **Pending** | Edge Functions verified against `karigar-dev`; speaker output and echo tail timing require physical phone speakers/mic. |
| 5 | Voice clarification & confirmation | Speak partial Hindi command (`"मेरी दुकान खोलो"`), answer clarification prompts, test inline price correction (`"नहीं, बीस नहीं, पच्चीस रुपये"`), inspect bilingual confirmation card, and confirm write | **Pending** | **Pending** | Automated E2E + Edge/SQL confirmation suites pass; live continuous voice turn latency needs phone verification. |
| 6 | Camera capture & photo upload | In Seller Studio -> Add Product / Photo coaching sheet, capture a real listing photo via camera, test low-light/aspect coaching tips, test Gallery fallback, verify EXIF stripping and `<= 512 KiB` JPEG upload to private `product-media` bucket | **Pending** | **Pending** | Storage RLS + Chrome web image selection verified; Android `image_picker` camera intent needs physical camera. |
| 7 | Full S3 Seller -> Admin -> Buyer -> Order journey | Use `./scripts/demo_karigar_dev.sh seed` on `karigar-dev`; Seller voice onboarding on Phone 1 -> Admin independent shop & product approvals on Phone 2 -> Buyer search, follow, multi-shop cart checkout & receipt -> Seller `"आज कितने ऑर्डर आए?"` order verification | **Pending** | **Pending** | Verified in Chrome Web against `karigar-dev` and Flutter integration harness; two-phone live run pending. |
| 8 | TalkBack, accessibility & performance | Enable Android **TalkBack**, set OS font size to **1.3x–2.0x** and **Remove animations**, traverse EN/HI/MR feeds, cart & Seller Studio checking focus order, >= 48dp touch targets, semantic labels, scroll smoothness and cold memory in profile mode | **Pending** | **Pending** | Widget harness verifies zero overflows at `2.0x`, `disableAnimations: true`, semantic labels, and `< 14 MiB` desktop decode cache. |
| 9 | Offline & error fallbacks | Toggle Airplane Mode mid-session across discovery, cart checkout and Seller Studio mic; verify clear localized retry errors, automatic Simple Mode fallback, editable typed command recovery, and no duplicate charges/writes on reconnect | **Pending** | **Pending** | Verified in automated fallback matrix (`phase_six_s3_and_fallbacks_test.dart`). |

### 10. Demo Recording Instructions (Before Shooting Video)

1. **Reset & seed fresh data** immediately before recording: `./scripts/demo_karigar_dev.sh reset && ./scripts/demo_karigar_dev.sh seed` (use a temporary `KARIGAR_DEMO_PASSWORD` and never show `.env.dev.json`, passwords, or Supabase secret panels on camera).
2. **Enable clean visual hygiene on Android**: Disable notifications (Do Not Disturb), set readable brightness, keep system font at default (and record one brief accessibility clip at `1.3x` / TalkBack if showcasing accessibility).
3. **Record on device or via ADB**: Use Android's built-in Screen Recorder with **Microphone + Media audio** (for Sarvam TTS/Hindi demo) or `adb shell screenrecord /sdcard/karigar-s3-demo.mp4` (`adb pull /sdcard/karigar-s3-demo.mp4` afterwards; max 180s per clip, or combine short scenes cleanly).
4. **Follow [DEMO_GUIDE.md](DEMO_GUIDE.md)** in sequence (`Seller Hindi voice clarify/confirm` -> `Independent Admin approvals` -> `Buyer multi-shop Demo checkout` -> `Seller "आज कितने ऑर्डर आए?"`), verbally highlighting **"Demo checkout — no real payment collected"**.
5. **Post-recording cleanup**: Run `./scripts/demo_karigar_dev.sh reset` after recording to leave `karigar-dev` clean.

## 2. Reproducible Automated & Hosted-Dev Measurements Recorded

### Widget Performance Benchmark (`test/performance_benchmark_test.dart`)

Measured identically under `390x844` Flutter test surface in Buyer Mode (`MarketStore` local catalog & 6 visible initial assets):

- **Baseline before Phase 5 optimizations**: `imageCacheBytes = 23,529,056` bytes (`6` images), `cartMutMaterialAppRebuilds = 3`, `cartMutBuyerHomeRebuilds = 3`, `cartMutProductTileRebuilds = 12` across 3 cart mutations, `repaintBoundaries = 6`.
- **After container-aware bounded `cacheWidth`, `CartIconButton`-scoped `ListenableBuilder`, `_KarigarAppState` shell diffing, and `RepaintBoundary` wrapping**:
  - `cartMutMaterialAppRebuilds`: `3 -> 0`
  - `cartMutBuyerHomeRebuilds`: `3 -> 0`
  - `cartMutProductTileRebuilds`: `12 -> 0`
  - `imageCacheBytes`: `23,529,056` (6 images) -> `12,121,040` bytes across 9 decoded images (`test/performance_benchmark_test.dart` enforces `< 14 MiB` and `0` spurious element rebuilds).

### Phase 6 Automated & Connected Web Gates (`phase-6-final-integration`)

- **Flutter & Dart**: `dart format --output=none --set-exit-if-changed lib test` (`102 files (0 changed)`), `flutter analyze` (`0 issues`), and `flutter test` (**79/79 passed**, 0 failed, 0 skipped, including S3 Hindi journey + error/fallback matrix and post-checkout refresh resilience).
- **Supabase Edge Functions**: `/opt/homebrew/bin/deno test --no-check supabase/functions` (**8/8 passed**) and `deno check supabase/functions/*/*.ts` (0 errors).
- **Hosted Dev Database (`karigar-dev` / `qbascxzkjnnkxfmksliz`)**: All 20 migrations applied; all 5 PostgreSQL RLS/security suites (`rls.sql`, `storage_rls.sql`, `seller_tools.sql`, `voice_actions.sql`, `social_rls.sql`) passing; idempotent demo seed & clean reset verified (`0` leftover demo rows).
- **Builds & Signing**: `flutter build web --dart-define-from-file=.env.dev.json` (`build/web`) and `flutter build apk --debug --dart-define-from-file=.env.dev.json` (`app-debug.apk`) succeeded; `gradlew assembleRelease` without `android/key.properties` fails explicitly without debug-key fallback.
- **Consolidated Chrome E2E (`http://127.0.0.1:4173` on `karigar-dev`)**: Passed Demo Mode fallback, Hindi Seller S3 voice clarify/confirm & pending review isolation, independent Admin seller + product approvals, Buyer discovery + multi-shop Cart (`2 separate orders`, `₹1,800` subtotal, `"Demo checkout — no real payment collected"`), Seller Hindi query (`"आज कितने ऑर्डर आए?"`), and Marathi Beta disabled-mic fallback (`"आज किती ऑर्डर आले?"`). Physical microphone, camera, speaker playback, and TalkBack remain **Pending** hardware above.
