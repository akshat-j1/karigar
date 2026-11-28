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

## Phase 2 voice enforcement

- Edge Functions verify the caller with Supabase Auth before reading or sending audio and text. Per-user and per-route rate limits are enforced atomically in PostgreSQL. Requests and vendor responses are excluded from application logs.
- STT accepts canonical mono PCM16 WAV at 16 kHz. Body bytes and header values must agree, enforcing the 25-second cap on the server. Groq receives the current transcript as data.
- A service-only role stages proposals. An HMAC binds the owner, action ID, intent and payload. Execute accepts ID and decision from the client, reads the private proposal, checks its HMAC, and calls a transaction under the caller's identity.
- The transaction locks the proposal, checks ownership, expiry and supersession, validates price and stock bounds, and writes only pending shops or products. A successful confirmation or cancellation consumes the proposal. Editing an action obtains a new proposal and invalidates the previous one.
- Sarvam receives microphone audio and, when spoken replies are enabled, response text. Groq receives eligible seller command text. The app keeps an editable typed path for providers that are unavailable.

## Future production requirements

1. Keep all third-party AI/STT/TTS keys (Wispr Flow, Sarvam, Groq, Azure) and Supabase service role keys strictly server-side (Edge Functions / API proxy), never bundled in Flutter `--dart-define` or APK assets.
2. Use the same server confirmation boundary for any additional voice mutations.
