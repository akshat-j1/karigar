# Security & Configuration

## Baseline audit summary

- **Credentials & environment**: The baseline scan found no matching credential patterns in checked files or Git history. `.env.example` is a JSON template with placeholders for the Supabase URL and public client key. `.gitignore` excludes `.env*` (except `.env.example`), `android/key.properties`, `*.jks`, and `*.keystore`.
- **Android permissions**: `AndroidManifest.xml` declares `RECORD_AUDIO` (for voice capture) and `INTERNET` (for future network/speech services), plus `<queries>` for `android.speech.RecognitionService`.
- **Signing & app ID**: `com.boldukaan.bol_dukaan` is preserved in `android/app/build.gradle.kts` with debug signing config for local builds. Release builds must configure a non-debug keystore via gitignored `android/key.properties` before distribution.
- **Demo data safety**: Demo orders, shopper profile, and seed listings are marked `isDemo: true`, and checkout dialogs clearly state no payment is collected. No real KYC documents or payment details are collected or stored.
- **Persistence resilience**: `LocalOrderRepository` catches malformed JSON entries without crashing or logging sensitive payloads.

## Phase 1 database enforcement

- Every marketplace table enables RLS. Anonymous reads can see only approved shops, offered products and their published media. The buyer feed uses a security-invoker view that also excludes unavailable listings owned by the current viewer.
- Column grants keep moderation and `is_admin` read-only for API clients. `review_shop` and `review_product` check the caller's own admin flag. Listing content edits to approved or rejected products return them to review. Price and stock edits preserve moderation.
- Orders and their lines are readable by the buyer and the seller of the order. Checkout uses the authenticated identity, database price and row locks. Direct client writes to orders and order items are disabled. The checkout records a simulated payment.
- Media objects use a private bucket. Seller upload authorization checks the owner, product, path, and review status. Buyer reads also require the media row to be attached to an offered listing. The app signs authorized media for five minutes. A URL already issued stays usable until it expires.

## Future production requirements

1. Keep all third-party AI/STT/TTS keys (Wispr Flow, Sarvam, Groq, Azure) and Supabase service role keys strictly server-side (Edge Functions / API proxy), never bundled in Flutter `--dart-define` or APK assets.
2. Validate and authorize all voice-triggered mutations server-side against `auth.uid()`.
3. Obtain explicit runtime microphone consent with clear user disclosure before recording audio.
