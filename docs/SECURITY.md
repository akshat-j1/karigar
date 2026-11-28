# Security & Configuration

## Baseline audit summary

- **Credentials & environment**: The baseline scan found no matching credential patterns in checked files or Git history. `.env.example` is a JSON template with placeholders for the Supabase URL and public client key. `.gitignore` excludes `.env*` (except `.env.example`), `android/key.properties`, `*.jks`, and `*.keystore`.
- **Android permissions**: `AndroidManifest.xml` declares `RECORD_AUDIO` (for voice capture) and `INTERNET` (for future network/speech services), plus `<queries>` for `android.speech.RecognitionService`.
- **Signing & app ID**: `com.boldukaan.bol_dukaan` is preserved in `android/app/build.gradle.kts` with debug signing config for local builds. Release builds must configure a non-debug keystore via gitignored `android/key.properties` before distribution.
- **Demo data safety**: Demo orders, shopper profile, and seed listings are marked `isDemo: true`, and checkout dialogs clearly state no payment is collected. No real KYC documents or payment details are collected or stored.
- **Persistence resilience**: `LocalOrderRepository` catches malformed JSON entries without crashing or logging sensitive payloads.

## Future production requirements

1. Keep all third-party AI/STT/TTS keys (Wispr Flow, Sarvam, Groq, Azure) and Supabase service role keys strictly server-side (Edge Functions / API proxy), never bundled in Flutter `--dart-define` or APK assets.
2. Enforce seller (`SellerApprovalStatus.approved`) and product (`ProductModerationStatus.approved`) gates via Supabase RLS and server-side RPCs.
3. Validate and authorize all voice-triggered mutations server-side against `auth.uid()`.
4. Obtain explicit runtime microphone consent with clear user disclosure before recording audio.
