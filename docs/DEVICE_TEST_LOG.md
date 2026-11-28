# Device Test & Verification Log

Honest record of verification executed to date and physical Android device runs still required before hackathon demo sign-off. Never infer or fabricate hardware runs.

## 1. Physical Android Hardware Matrix (Pending Device Attachment)

No physical Android handset (`adb devices` = 0 connected) or local emulator is attached in this macOS workstation environment, so hardware-specific tests remain **Pending**:

| Check Area | Target Verification | Device 1 Status | Device 2 Status | Notes |
| --- | --- | --- | --- | --- |
| Live Microphone Hindi Voice Capture (S2) | Speak Hindi command -> Sarvam STT -> Groq slot fill -> Hindi correction ("नहीं, पच्चीस रुपये") -> confirm write | **Pending** | **Pending** | Edge Functions (`voice-transcribe`, `voice-interpret`, `actions-execute`) verified separately against hosted `karigar-dev`; phone mic capture (`DeviceSpeechService` / PCM recording) requires real Android hardware. |
| Spoken Playback & Echo Control | Enable spoken replies / hands-free cleanly where supported and test speaker/mic switching | **Pending** | **Pending** | `LanguageCapabilities` honestly leaves client `textToSpeechSupport = unavailable` until speaker playback is verified on handset hardware. |
| Camera Capture & Gallery Fallback | Capture listing photo, check isolate photo quality guidance, upload <= 512 KiB JPEG draft | **Pending** | **Pending** | Storage upload path & moderation verified in Chrome Web and SQL RLS suites; Android `image_picker` camera flow needs hardware test. |
| TalkBack & OS Font Magnification (`1.3x`–`2.0x`) | Navigate EN/HI/MR discovery, cart, detail, and Seller Studio using TalkBack focus order & Reduced Motion | **Pending** | **Pending** | Verified in Flutter widget harness (`motion_and_accessibility_test.dart`, `360x800` at `1.3x` and `2.0x`, `disableAnimations: true`, 48dp targets & semantic labels). |
| Mid-Range Android Frame & Memory Profiling | Record startup time, scroll jank, and decoded bitmap memory under Android profile mode | **Pending** | **Pending** | Widget harness recorded decoded image cache savings and zero off-target cart rebuilds (`performance_benchmark_test.dart`). |

## 2. Reproducible Automated & Hosted-Dev Measurements Recorded

### Widget Performance Benchmark (`test/performance_benchmark_test.dart`)

Measured identically under `390x844` Flutter test surface in Buyer Mode (`MarketStore` local catalog & 6 visible initial assets):

- **Baseline before M5 edits**: `imageCacheBytes = 23,529,056` bytes (`6` images), `cartMutMaterialAppRebuilds = 3`, `cartMutBuyerHomeRebuilds = 3`, `cartMutProductTileRebuilds = 12` across 3 cart mutations, `repaintBoundaries = 6`.
- **After M5 container-aware bounded `cacheWidth`, `CartIconButton`-scoped `ListenableBuilder`, `_KarigarAppState` shell diffing, and `RepaintBoundary` wrapping**:
  - `cartMutMaterialAppRebuilds`: `3 -> 0`
  - `cartMutBuyerHomeRebuilds`: `3 -> 0`
  - `cartMutProductTileRebuilds`: `12 -> 0`
  - `imageCacheBytes`: `23,529,056` (6 images) -> `12,121,040` bytes across 9 decoded images (~48.5% total cache reduction, ~65.7% reduction per image; `test/performance_benchmark_test.dart` enforces `< 14 MiB` and `0` spurious element rebuilds).

### Flutter Offline Gate (`phase-5-multilingual-polish`)

- **Static checks**: `dart format --output=none --set-exit-if-changed lib test` (101 files, 0 changed), `flutter analyze` (0 issues).
- **Automated suite**: `flutter test` (**73 tests passing**, 0 failures, 0 skipped), including ARB key/placeholder parity across EN/HI/MR, Marathi capability gating, reduced-motion transitions, 48dp touch targets & semantic labels, `360x800` `1.3x` & `2.0x` scaling without overflow, and regression performance guards.
- **Builds**: `flutter build web --dart-define-from-file=.env.dev.json` (`build/web`) and `flutter build apk --debug` (`app-debug.apk`).

### Hosted Dev Backend (`karigar-dev` / `qbascxzkjnnkxfmksliz`)

- All 20 migrations applied through `20261128002000_profile_language_marathi.sql`.
- All 5 PostgreSQL RLS/security suites (`rls.sql`, `storage_rls.sql`, `seller_tools.sql`, `voice_actions.sql`, `social_rls.sql`) executed with `ON_ERROR_STOP` via `supabase db query --remote` and passed cleanly (0 failures; zero leftover synthetic auth users).
