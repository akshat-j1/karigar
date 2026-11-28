# Security & Configuration

## Baseline audit summary

- **Credentials & environment**: The baseline scan found no matching credential patterns in checked files or Git history. The setup guide includes a JSON example with placeholders for the Supabase URL and public client key. `.gitignore` excludes `.env*` (except `.env.example`), `android/key.properties`, `*.jks`, and `*.keystore`.
- **Android permissions**: `AndroidManifest.xml` declares `RECORD_AUDIO` (for voice capture) and `INTERNET` (for future network/speech services), plus `<queries>` for `android.speech.RecognitionService`.
- **Signing & app ID**: `com.boldukaan.bol_dukaan` is preserved in `android/app/build.gradle.kts` with debug signing config for local builds. Release builds must configure a non-debug keystore via gitignored `android/key.properties` before distribution.
- **Demo data safety**: Demo orders, shopper profile, and seed listings are marked `isDemo: true`, and checkout dialogs clearly state no payment is collected. No real KYC documents or payment details are collected or stored.
- **Persistence resilience**: `LocalOrderRepository` catches malformed JSON entries without crashing or logging sensitive payloads.

## Phase 1 database enforcement

- Every marketplace table enables RLS. Anonymous reads can see only approved shops, offered products and their published media. The buyer feed uses a security-invoker view that also excludes unavailable listings owned by the current viewer.
- Column grants keep moderation and `is_admin` read-only for API clients. The admin review RPCs check the caller’s own admin flag and the reviewed version. Listing content edits to approved or rejected products return them to review. Price and stock edits preserve moderation.
- Orders and their lines are readable by the buyer and the seller of the order. Checkout uses the authenticated identity, database price and row locks. Direct client writes to orders and order items are disabled. The checkout records a simulated payment.
- Media objects use a private bucket. Seller upload authorization checks the owner, product, path, and review status. Buyer reads also require the media row to be attached to an offered listing. The app signs authorized media for five minutes. A URL already issued stays usable until it expires.

## Phase 2 voice enforcement

- Edge Functions verify the caller with Supabase Auth before reading or sending audio and text. Per-user and per-route rate limits are enforced atomically in PostgreSQL. Requests and vendor responses are excluded from application logs.
- STT accepts canonical mono PCM16 WAV at 16 kHz. Body bytes and header values must agree, enforcing the 25-second cap on the server. Groq receives the current transcript as data.
- A service-only role stages proposals. An HMAC binds the owner, action ID, intent and payload. Execute accepts ID and decision from the client, reads the private proposal, checks its HMAC, and calls a transaction under the caller's identity.
- The transaction locks the proposal, checks ownership, expiry and supersession, validates numeric bounds, and applies the identified creation, stock, or private ledger action. A successful confirmation or cancellation consumes the proposal. Editing an action obtains a new proposal and invalidates the previous one.
- Sarvam receives microphone audio and, when spoken replies are enabled, response text. Groq receives eligible seller command text. The app keeps an editable typed path for providers that are unavailable.

## Phase 3 seller tools

- Simulated verification collects shop and artisan names, city, and craft. The optional identity-photo placeholder is text. Submission freezes the reviewed shop fields until rejection permits correction and resubmission. There is no identity upload control and no Aadhaar or PAN data model.
- The app derives admin capability from the signed-in profile. PostgreSQL checks `is_admin` for moderation. Seller and product decisions affect separate rows, and the database logs each decision. Draft media reads are limited to authorized owners and reviewers until the listing passes both public gates.
- JPEG preparation strips EXIF, caps pixel dimensions and output bytes, and uses a private, draft-scoped Storage path. The application presents localized quality issues before upload.
- Seller writes check ownership. Order transitions lock the order and restore item quantities once on cancellation. Earnings exclude cancellations. Khata reads and writes are shop-scoped, including for a reviewer who is not the shop owner. The app labels sample balances and simulated earnings.
- Voice inventory and ledger actions use the signed, single-use proposal path. The backend reconciles and bounds quantities and INR amounts. Voice settlement requires one unambiguous outstanding entry.
- Admin product review checks a revision that changes with listing content, price, and draft photo attachments. Older unversioned approval RPCs are inaccessible to clients.
- Stock writes reserve headroom for cancellation restores. Voice payment proposals bind the owner’s unique outstanding entry before confirmation, and execution rechecks the bound entry.
- An account change closes existing routes, including the private ledger and moderation queue. Seller tools also check that the shop matches the one that opened the route.

## Phase 4 buyer marketplace & social controls

- Multi-shop checkout validates current public catalog availability and stock before committing per-shop `place_order` RPC calls with persistent per-shop idempotency keys, removing completed shop lines immediately so partial-failure retries cannot duplicate successful orders.
- `public_social_posts` (`with (security_invoker = true)`) exposes only published stories belonging to `approved` seller shops, blocking pending/suspended stories even for the shop owner on public feeds.
- `social_post_owner_insert` restricts new stories to `approved` shop owners and checks that uploaded story `media_path` values stay scoped to `(select auth.uid())::text/...` to prevent cross-tenant storage path references in `social_object_public_read`.
- `follows` keeps per-user follow rows private (`user_id = (select auth.uid())`), restricts following to `approved` shops, and exposes only aggregate counts for `approved` shops via `shop_follower_counts` (`SECURITY DEFINER`, `set search_path = ''`).

## Phase 6 full-repository & artifact security audit

- **RLS, RPC & moderation boundaries**: Verified all 20 migrations and 5 remote Supabase SQL test suites (`rls.sql`, `storage_rls.sql`, `seller_tools.sql`, `voice_actions.sql`, `social_rls.sql`) against `karigar-dev`. Buyer feeds read through `public_catalog` and `public_social_posts` (`security_invoker = true`), requiring both seller `approval_status = 'approved'` and product `moderation_status = 'approved'` + `stock_count > 0`. Admin approval RPCs (`admin_review_seller`, `admin_review_product`) enforce `is_market_admin()`, lock version/revision stamps, and audit transitions into `moderation_events`.
- **Storage access**: `product-media` bucket remains private (`524288` byte limit; MIME allowlist `jpeg`/`png`/`webp`). Draft objects are readable only by the shop owner or `is_market_admin()`, and public signed reads require either an approved public listing (`product_object_public_read`) or an approved published story (`social_object_public_read`) scoped to `<uid>/...`.
- **Edge Functions & voice confirmation**: All 5 Edge Functions (`voice-capabilities`, `voice-transcribe`, `voice-interpret`, `actions-execute`, `voice-speak`) enforce Bearer JWT verification via `/auth/v1/user`, reject anonymous users, enforce atomic PostgreSQL rate limits (`consume_voice_limit`), and keep raw transcripts/keys out of logs. Write intents require a single-use HMAC-SHA256-bound `pending_actions` row executed under the caller's identity via `execute_voice_action`.
- **Checkout & session integrity fixes**: Hardened `MarketStore.checkoutCart` so a transient error in trailing catalog `refresh()` after one or more committed `place_order` RPCs preserves and returns `CartCheckoutResult` receipts instead of masking committed orders; guarded `SarvamTextToSpeech.speak` and `SellerOnboarding` TTS prompts so non-TTS locales (such as Marathi `mr`) never send unsupported language codes to `voice-speak`.
- **Git history & client build scan**: Full `git rev-list --all` secret scan confirmed zero hardcoded `service_role`, Sarvam, Groq, HMAC, or Supabase personal token values in tracked history (`.env*` except `.env.example`, `android/key.properties`, `*.jks`, and `*.keystore` remain gitignored). Scans of `build/app/outputs/flutter-apk/app-debug.apk` (`assets/flutter_assets/kernel_blob.bin`) and `build/web/main.dart.js` confirmed zero bundled server secrets or `.env` assets.

## Future production requirements

1. Keep all third-party AI/STT/TTS keys (Wispr Flow, Sarvam, Groq, Azure) and Supabase service role keys strictly server-side (Edge Functions / API proxy), never bundled in Flutter `--dart-define` or APK assets.
2. Use the same server confirmation boundary for any additional voice mutations.
