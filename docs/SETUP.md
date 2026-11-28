# Setup guide

Goal: a new developer goes from zero to the app running on an Android phone in under an hour. Sections 1–3 are enough for demo mode (no keys). Sections 4–6 are needed from Phase 1/2.

## 1. Prerequisites

| Tool | Version | Check |
| --- | --- | --- |
| Git | any recent | `git --version` |
| Flutter (stable) | 3.50.x, Dart 3.14 (what `pubspec.yaml` requires) | `flutter --version` |
| Android SDK | platform-tools, SDK platform, build-tools, and command-line tools | `adb version` and `flutter doctor -v` |
| JDK | Android Studio's bundled JDK (17/21) normally works. The baseline was validated on Temurin 25; the Gradle config targets Java 17 | `java -version` |
| Node 20+ | for the Supabase CLI via `npx` (Phase 1+) | `node -v` |
| Supabase CLI | latest (`npx supabase --version`) | Phase 1+ |
| Claude Code | latest | `claude --version` |

Install Flutter from the [SDK archive](https://docs.flutter.dev/install/archive). Add its `bin` directory and the Android SDK's `platform-tools` directory to PATH. On Windows, the default SDK path is `%LOCALAPPDATA%\Android\Sdk`. Restart VS Code after changing the user PATH, then open a new PowerShell terminal and run `Get-Command flutter,dart,adb`.

Use Android Studio's SDK Manager to install **Android SDK Command-line Tools (latest)**, or follow the [standalone SDK Manager setup](https://developer.android.com/tools/sdkmanager). Then run:

```sh
flutter config --android-sdk "<path to Android SDK>"   # only if not auto-detected
flutter doctor -v                                       # fix every red item for Android
flutter doctor --android-licenses                       # accept all
flutter doctor -v                                       # confirm Android toolchain passes
```

Visual Studio's C++ toolchain is only required for Windows desktop builds. VS Code is sufficient for editing and running the Android app.

## 2. Get the code and run the baseline

```sh
git clone <repo-url> karigar && cd karigar
flutter pub get          # also generates l10n (flutter.generate: true)
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test             # expect 17 tests passing at baseline
```

`android/local.properties` is machine-specific and gitignored; Flutter writes it. If Gradle cannot find the SDK, set `sdk.dir` there or export `ANDROID_HOME`.

## 3. Run on a device

Use a **physical Android phone** for anything involving voice. Emulators often lack a speech recognition service and a working microphone path.

1. Phone: Settings → About → tap Build number 7 times → Developer options → enable USB debugging.
2. Connect by USB, accept the RSA prompt, then `adb devices` must list it (`flutter devices` too).
3. Install Hindi + English offline speech packs: Settings → System → Languages → Voice/Google speech services → offline speech recognition. This matters for `DeviceSpeechService`.
4. `flutter run` (demo mode, no keys). Grant the microphone permission when asked.
5. Debug APK: `flutter build apk --debug` → `build/app/outputs/flutter-apk/app-debug.apk`; install with `adb install -r <apk>`.

The first Android build can install additional SDK platforms and the Flutter-pinned NDK after licenses are accepted. Let Gradle finish those downloads before retrying.

Wireless debugging works too (`adb pair`, `adb connect`) if you have no cable.

## 4. Supabase (Phase 1)

One person creates the project; everyone else gets the URL and anon key from them (never the service-role key).

1. https://supabase.com → New project (region near India, e.g. Mumbai if offered). Save the database password in your password manager.
2. Copy **Project URL** from the project's Connect dialog and the **legacy anon public key** from Settings → API Keys. The Phase 1 config uses `SUPABASE_ANON_KEY`. Supabase recommends publishable keys for new integrations, and Phase 1 should verify support before moving to that key type. See [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys).
3. Enable Email under Authentication → Sign In / Providers. Turn **Confirm email** off for the dev project so sign-up works instantly. See [Supabase hosted Auth testing](https://supabase.com/docs/guides/auth/testing-auth-flows).
4. Link the repo (once the Phase 1 prompt has created `supabase/`):

```sh
npx supabase login
npx supabase link --project-ref <ref>      # ref = the subdomain in the project URL
npx supabase db push                        # applies supabase/migrations/*
```

5. Create the local client config (gitignored by `.env*`):

```sh
cp .env.example .env.dev.json
# edit: SUPABASE_URL and SUPABASE_ANON_KEY
flutter run --dart-define-from-file=.env.dev.json
```

In PowerShell, use `Copy-Item .env.example .env.dev.json` the first time and `npx.cmd supabase ...` if execution policy blocks `npx.ps1`. Confirm the local file is ignored with `git check-ignore .env.dev.json`.

6. Make yourself admin (Phase 3 uses it), in the SQL editor after signing up once in the app:

```sql
update public.profiles set is_admin = true where id = (select id from auth.users where email = 'you@example.com');
```

Without the two values the app runs in demo mode with local data and a visible demo label.

## 5. AI and voice keys (Phase 2+), server-side only

These go into Supabase secrets. They never go into Flutter code, `.env.dev.json`, or Git.

```sh
npx supabase secrets set SARVAM_API_KEY=...        # speech-to-text (and TTS if used)
npx supabase secrets set GROQ_API_KEY=...          # intent extraction
npx supabase secrets set ACTION_HMAC_SECRET=$(openssl rand -hex 32)   # signs confirmation tokens
# optional, only if a TTS provider other than Sarvam is chosen:
# npx supabase secrets set AZURE_SPEECH_KEY=... AZURE_SPEECH_REGION=...
npx supabase functions deploy voice-transcribe voice-interpret actions-execute
npx supabase secrets list                           # names only; confirm they exist
```

- Sarvam: create an account at https://www.sarvam.ai and generate an API key in the dashboard.
- Groq: https://console.groq.com → API Keys.
- Wispr Flow: partner-gated and unconfirmed. Not required; the Sarvam path is the default.
- Verify model names and limits in each vendor's current docs before coding; `docs/API_CONTRACTS.md` may be stale.
- Local function testing: `npx supabase functions serve --env-file supabase/.env.local` (gitignore that file; add it to `.gitignore` if the prompt has not).

## 6. Working with Claude Code (the self-loop)

1. `cd karigar && claude`. It loads `CLAUDE.md` (which imports `AGENTS.md`) automatically.
2. First time only: paste `prompts/00-audit-and-baseline.md`.
3. Then one phase at a time: paste the matching `prompts/0N-*.md`. Each phase prompt loops slice by slice with the gate and updates `docs/HANDOFF.md` as it goes.
4. Starting a later session or taking over from someone: type `/resume` (reads HANDOFF, verifies the gate, continues). Before you stop: `/handoff`.
5. Suggested permissions: allow `flutter`, `dart`, `git`, `npx supabase`, `adb`; keep prompts for anything that deletes, force-pushes or touches secrets.
6. Branch per phase (`phase-1-backend-auth`), merge to `main` only when the phase exit criteria and `prompts/review-phase.md` are done.

## 7. Release signing (Phase 6)

```sh
keytool -genkey -v -keystore ~/karigar-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias karigar
```

Create `android/key.properties` (gitignored) and wire it in `android/app/build.gradle.kts`; then `flutter build apk --release --dart-define-from-file=.env.dev.json`. Keep the keystore backed up outside the repo. Do not change the application id.

## Troubleshooting

- `flutter doctor` complains about licenses: `flutter doctor --android-licenses`.
- If `sdkmanager.bat` rejects a verified JDK 25.0.0 as older than 17, its Windows launcher is misreading the version. Use a patched JDK or set `$env:SKIP_JDK_VERSION_CHECK = '1'` in the current PowerShell terminal before running the license command, after verifying `java -version` is at least 17.
- Gradle/JDK mismatch errors: point Flutter at Android Studio's JDK with `flutter config --jdk-dir "<AS>/jbr"`. Compare `flutter doctor -v` with `java -version` to see which runtime Flutter selected.
- Strings missing after editing ARB: `flutter gen-l10n`.
- Mic does nothing: check permission in app settings, offline speech packs installed, and that the typed fallback in the voice sheet still works.
- Supabase auth errors "Email not confirmed": disable Confirm email in the dev project.
- `db push` conflicts: never edit an applied migration; add a new one.
