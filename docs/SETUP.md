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
cd karigar
flutter pub get          # also generates l10n (flutter.generate: true)
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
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

The teammate export already contains the public client configuration for `karigar-dev`. For normal app development, follow the run instructions in [README.md](../README.md). The following provisioning steps are for maintainers setting up a separate Supabase project.

1. https://supabase.com → New project (region near India, e.g. Mumbai if offered). Save the database password in your password manager.
2. Copy the **Project URL** and the **publishable key** or **legacy anon public key**. Enter the public key under `SUPABASE_ANON_KEY` in the app's build configuration. [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys)
3. Enable Email under Authentication → Sign In / Providers. Turn **Confirm email** off for the dev project so sign-up works instantly. See [Supabase hosted Auth testing](https://supabase.com/docs/guides/auth/testing-auth-flows).
4. For your designated dev project, sign in, link and apply the migrations:

```sh
npx supabase login
npx supabase link --project-ref <ref>      # ref = the subdomain in the project URL
npx supabase db push --remote               # applies supabase/migrations/*
```

5. Save the client configuration as the ignored file `.env.dev.json`, then replace both placeholders:

```json
{
  "SUPABASE_URL": "https://YOUR-PROJECT-REF.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR-ANON-PUBLIC-KEY"
}
```

```sh
flutter run --dart-define-from-file=.env.dev.json
# Or run Chrome web preview connected to the dev backend:
flutter run -d chrome --dart-define-from-file=.env.dev.json
```

In PowerShell, use `npx.cmd supabase ...` if execution policy blocks `npx.ps1`. Confirm the local file is ignored with `git check-ignore .env.dev.json`.

6. Bootstrap a separate admin account in the SQL editor after signing it up. Use this account in Seller Studio to review submitted sellers and pending listings.

```sql
update public.profiles set is_admin = true where id = (select id from auth.users where email = 'you@example.com');
```

Without the two configured values, or with the placeholders above, the app opens local demo mode with a “Demo data” label. In a configured build, “Continue in demo mode” opens a separate local store. Use “Use a Karigar account” on Welcome or in the demo profile/shop to return to the configured backend.

### Verify the database locally

Use Docker and the Supabase CLI to start a new local stack. Use the local database password printed by the CLI if psql prompts. The scripts roll their fixtures back. Run them against a disposable database with `psql` available:

```sh
npx supabase start
psql postgresql://postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f supabase/tests/rls.sql
psql postgresql://postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f supabase/tests/storage_rls.sql
psql postgresql://postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f supabase/tests/seller_tools.sql
psql postgresql://postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f supabase/tests/voice_actions.sql
psql postgresql://postgres@127.0.0.1:54322/postgres -v ON_ERROR_STOP=1 -f supabase/tests/social_rls.sql
```

If reusing a local stack, use `supabase migration list` and `supabase db push` with CLI 3.4+ to verify and apply pending versions. For the Phase 7 hosted rollout, follow [Hosted Apply](HOSTED_APPLY_PHASE7.md). [Supabase local development](https://supabase.com/docs/guides/local-development/cli-workflows)

To run fresh PostgreSQL migration and SQL suites with Supabase auth/storage stubs:

```sh
npm install --prefix /tmp/karigar-phase7-sql --no-audit --no-fund @electric-sql/pglite@0.6.1
KARIGAR_PGLITE_MODULE=/tmp/karigar-phase7-sql/node_modules/@electric-sql/pglite/dist/index.js node scripts/verify_phase7_sql.mjs
```

On Windows, the local verification tools can be installed in the checkout's ignored `node_modules`:

```powershell
npm.cmd install --no-save --package-lock=false @electric-sql/pglite@0.6.1 deno@2.9.6
node scripts/verify_phase7_sql.mjs
.\node_modules\.bin\deno.cmd test --no-check --allow-read=supabase/functions supabase/functions
$sourceFiles = rg --files supabase/functions -g '*.ts'
.\node_modules\.bin\deno.cmd check @sourceFiles
```

For S1, use separate seller and buyer sessions. Submit seller verification in Seller Studio, then create a listing with quantity 1. As the admin account, approve the seller and listing separately through the admin queue. Confirm the buyer feed stays empty until both reviews pass. Refresh Buyer Mode, place a demo order, then refresh Seller Studio and open Orders. Check that the order remains visible after the listing sells out. See [HANDOFF](HANDOFF.md) for verification results.

## 5. AI and voice keys (Phase 2+), server-side only

These go into Supabase secrets. They never go into Flutter code, `.env.dev.json`, or Git.

```sh
npx supabase secrets set ACTION_HMAC_SECRET=$(openssl rand -hex 32)   # signs confirmation tokens
# Add SARVAM_API_KEY and GROQ_API_KEY in the Supabase Dashboard Edge Function Secrets UI (or via env-file, never shell history)
npx supabase functions deploy voice-capabilities voice-transcribe voice-interpret actions-execute voice-speak --use-api
npx supabase secrets list                           # names/digests only; confirm they exist
```

- Sarvam: create an account at https://www.sarvam.ai and generate an API key in the dashboard.
- Groq: https://console.groq.com → API Keys.
- Required project-managed Edge secrets are `ACTION_HMAC_SECRET`, `SARVAM_API_KEY` and `GROQ_API_KEY`. Keep the existing signing secret on deployed projects.
- Supabase runtime supplies `SUPABASE_URL` and a public key via `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_ANON_KEY` or the default entry of `SUPABASE_PUBLISHABLE_KEYS`. The server uses `SUPABASE_SERVICE_ROLE_KEY` or the default entry of `SUPABASE_SECRET_KEYS`. These alternative names cover both runtime formats.
- Optional `STT_PROVIDER` and `TTS_PROVIDER` default to `sarvam`. With cloud TTS unavailable, Saathi reads English and Hindi replies using Android text-to-speech or browser speech synthesis. Demo mode goes straight to device speech. The typed Studio input remains available.
- Run offline vendor mocks with `deno test --allow-read=supabase/functions supabase/functions` and type-check with `deno check supabase/functions/*/*.ts`. Apply migrations to a disposable database before running every `supabase/tests/*.sql` file. Alternatively use the PGlite harness below.
- Use the linked dev database setup in §4 before deploying these functions. For a local Supabase stack, `npx supabase functions serve --env-file supabase/.env.local` reads ignored server-only configuration.
- On an Android phone, sign in and prepare a shop. In Seller Studio, tap the mic, record a Hindi creation command, complete the requested fields, then say “नहीं, बीस नहीं, पच्चीस रुपये” before confirming. Verify the pending listing shows ₹25 and ask “आज कितने ऑर्डर आए?” Verify the typed path with microphone permission denied.

### Two-minute Saathi audio check

1. On a phone with the debug app already running, raise media volume and open Seller Studio. In **Shop**, check that **Read replies aloud** is on. Select English or Hindi.
2. Tap **Ask the studio** and type “How many orders today?” or “आज कितने ऑर्डर आए?” Leave the reply open until audio ends. In connected mode, a successful cloud run shows `TTS requested`, a byte count, `Play started`, and `Play finished`.
3. Repeat in Demo Mode, optionally with airplane mode on, to check device speech with an installed voice for that language. On web, use **Tap to hear** if autoplay is blocked. A debug build displays the playback stages or the failure reason in the reply card.

### Recording demo

1. Choose **Continue in demo mode** on the sign-in screen. With an unconfigured app, the same entry is in Buyer Mode → Profile. It opens Seller Studio as the local Meera account. Choose Hindi for the video and use the lines in [DEMO_SCRIPT.md](DEMO_SCRIPT.md). The typed input also accepts Wispr Flow dictation.
2. Say or type the affirmative line at each review, or tap **Confirm**. After the listing is saved, open **Shop → Admin review**. Approve Meera Pottery under **Sellers**, then the kulhad under **Products**. Both reviews are required before the buyer feed shows the listing. Complete **Demo checkout** before asking Saathi for today's orders.
3. Long-press the Karigar logo and confirm **Reset recording demo** between takes. The app recreates the local marketplace and opens Seller Studio again. Demo mode and language survive a restart. Shops, listings, cart and orders created during a take are session data.

Scripted lines run offline using the bundled asset and device speech. A miss uses the usual local interpreter when there is no hosted demo session. To test hosted Groq on a miss, sign in as `demo-seller-fresh@demo.karigar.example.com` first, then enter demo mode from the connected account. The local approval and checkout path stays isolated from hosted data. Hosted fixtures are managed from the dev checkout with `./scripts/demo_karigar_dev.sh` by an operator with the existing dev credentials.

### Phase 3 seller and admin walkthrough

1. In Seller Studio → Shop, submit simulated verification with a sample shop name, artisan, city and craft. Create a pending product and add a product photo from its card. Use the gallery if the camera is unavailable.
2. Sign in as the admin account configured in §4. In Seller Studio → Shop → Admin review, approve the seller. Verify in a separate Buyer Mode session that the pending product is still hidden. Review the product, then refresh the buyer feed.
3. Place a demo order as the buyer. In Seller Studio, pull to refresh Orders and open the detail. Verify fulfillment advances only one step and that cancelling a separate order restores stock. Confirm the cancelled order is excluded from simulated earnings.
4. Open Seller tools to edit stock and add a sample khata entry. Try “stock 10 कर दो” in a one-product shop and confirm the proposed value. Record a matching sample payment and verify the entry is marked paid.

## 6. Working with Claude Code (the self-loop)

1. `cd karigar && claude`. It loads `CLAUDE.md` (which imports `AGENTS.md`) automatically.
2. First time only: paste `prompts/00-audit-and-baseline.md`.
3. Then one phase at a time: paste the matching `prompts/0N-*.md`. Each phase prompt loops slice by slice with the gate and updates `docs/HANDOFF.md` as it goes.
4. Starting a later session or taking over from someone: type `/resume` (reads HANDOFF, verifies the gate, continues). Before you stop: `/handoff`.
5. Suggested permissions: allow `flutter`, `dart`, `git`, `npx supabase`, `adb`; keep prompts for anything that deletes, force-pushes or touches secrets.
6. Branch per phase (`phase-1-backend-auth`), merge to `main` only when the phase exit criteria and `prompts/review-phase.md` are done.

## 7. Release signing & environments (Phase 6)

`android/app/build.gradle.kts` uses `applicationId = "com.karigar.teammate"` in this export and reads external release signing metadata from gitignored `android/key.properties`. Debug builds (`flutter build apk --debug`) continue using the Android debug keystore without requiring `key.properties`, while release builds fail explicitly if `android/key.properties` or its keystore is missing instead of silently signing with debug keys.

### Generate and back up a release keystore

Only generate a permanent upload/release keystore when you are ready to ship production builds, and store it **outside the Git repository**:

```sh
keytool -genkeypair -v -keystore ~/karigar-upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias karigar-upload
```

1. **Back up immediately**: Save the `.jks` file and passwords in at least two offline/encrypted locations (for example, your password manager and an encrypted hardware backup). Losing an upload keystore blocks Play Store app updates unless Play App Signing key reset is available.
2. **Record the fingerprint**: Run `keytool -list -v -keystore ~/karigar-upload-keystore.jks -alias karigar-upload` and keep the SHA-256 certificate fingerprint in your release notes.
3. **Create gitignored `android/key.properties`** locally (never commit this file or any `.jks`/`.keystore`):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=karigar-upload
storeFile=/absolute/path/to/karigar-upload-keystore.jks
```

### Development vs. Production environments

| Setting | Development (`karigar-dev`) | Future Production |
| --- | --- | --- |
| Supabase project | `karigar-dev` (`qbascxzkjnnkxfmksliz`) | Separate dedicated production Supabase project |
| Flutter config file | `.env.dev.json` (gitignored, dev URL + anon key) | Separate `.env.prod.json` (gitignored, prod URL + anon key) |
| Edge Function secrets | Dev `SARVAM_API_KEY`, `GROQ_API_KEY`, `ACTION_HMAC_SECRET` | Separate production API keys & fresh `ACTION_HMAC_SECRET` |
| Email confirmation | Off for fast dev testing | Enabled (`Confirm email = true`) with branded templates |
| APK distribution | Debug/internal QA testing only (**never distribute as prod**) | Signed release AAB/APK built strictly with `--dart-define-from-file=.env.prod.json` |

Once a separate production Supabase project and `android/key.properties` are ready:

```sh
flutter build appbundle --release --dart-define-from-file=.env.prod.json
```

## Troubleshooting

- `flutter doctor` complains about licenses: `flutter doctor --android-licenses`.
- If `sdkmanager.bat` rejects a verified JDK 25.0.0 as older than 17, its Windows launcher is misreading the version. Use a patched JDK or set `$env:SKIP_JDK_VERSION_CHECK = '1'` in the current PowerShell terminal before running the license command, after verifying `java -version` is at least 17.
- Gradle/JDK mismatch errors: point Flutter at Android Studio's JDK with `flutter config --jdk-dir "<AS>/jbr"`. Compare `flutter doctor -v` with `java -version` to see which runtime Flutter selected.
- Strings missing after editing ARB: `flutter gen-l10n`.
- Mic does nothing: check permission in app settings, offline speech packs installed, and that the typed fallback in the voice sheet still works.
- Supabase auth errors "Email not confirmed": disable Confirm email in the dev project.
- `db push` conflicts: never edit an applied migration; add a new one.
