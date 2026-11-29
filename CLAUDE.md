# Karigar — working agreement for Claude Code

@AGENTS.md

Karigar (कारीगर) is a voice-first social-commerce Android app for Indian artisans: a Pinterest-style **Buyer Mode** and a voice-first **Seller Studio** over one shared data layer. Flutter/Dart client, Supabase backend (Phase 1+), Sarvam/Wispr speech and Groq intent extraction behind server-side Edge Functions.

**Start every session by reading `docs/HANDOFF.md`.** It says which phase and slice is current, what is blocked, and what to do next. End every session by updating it (see "Handoff protocol").

## Stack and commands

- Flutter stable (repo baseline: Flutter 3.50.1 / Dart 3.14, `pubspec.yaml` requires `sdk ^3.14.0`). Android is the device validation target. The repo also supports a Chrome web preview. See `docs/SETUP.md` and `README.md`.
- State: one `ChangeNotifier` (`MarketStore`) over repository interfaces. UI uses `ListenableBuilder`. Do not add a second state-management library without recording a decision in `docs/DECISIONS.md`.
- The teammate export uses Android application ID `com.karigar.teammate` for a separate debug install.

```sh
flutter pub get
dart format lib test                      # fix formatting
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run                               # demo mode, no keys needed
flutter run --dart-define-from-file=.env.dev.json   # Supabase mode (Phase 1+)
flutter build apk --debug
```

**The gate** = format check + `flutter analyze` + `flutter test`, all green. A slice is not done until the gate passes and you have said so with the actual output, not from memory.

## Architecture rules (hard)

1. Layout: `lib/src/core/` (contracts, repository interfaces, store, theme, shared widgets) and `lib/src/features/{buyer,seller,backend}/`. Feature UI depends on `core/` and `l10n/` only, never on `features/backend/*` implementations or on another feature.
2. New data capability = extend the interface in `core/repositories/`, implement it in `features/backend/local/` (demo) **and** `features/backend/supabase/` (real). Swap happens in one place (`MarketStore` construction / `AppConfig`). Demo mode must keep working with zero keys.
3. Repositories expose a synchronous cached snapshot (e.g. `currentPublicCatalog`, `cachedOrders`) for first-frame rendering plus async methods. Supabase implementations must keep that shape and notify the store after refresh.
4. `Experience` (buyer/seller mode preference) is never authorization. Authorization is `SellerShop.approvalStatus` and `Product.moderationStatus`, checked independently, in the database (RLS/RPC), not only in Dart. Public listings/purchases require: seller `approved` AND product `approved` AND `stockCount > 0` (`Product.isOfferedForSale`).
5. Every mutating voice intent returns `requiresConfirmation == true`, executes only through a server-validated, single-use confirmation, and always has a typed/touch path and an editable transcript. Spoken amounts and quantities are reconciled against the raw transcript server-side (`SpokenAmountGuardrail`).
6. Anything simulated stays labeled: `isDemo`, `PaymentStatus.simulated`, "Demo checkout — no payment is collected". Never present mock data or a stub provider as real.
7. UI strings go in ARB (`lib/l10n/app_en.arb`, `app_hi.arb`, same keys in both; regenerate with `flutter gen-l10n` or `flutter pub get`). Do not add new inline `store.t('en','hi')` strings; migrate when touching a screen.

## Security (non-negotiable)

- The APK may contain only the Supabase URL and anon key (public by design, protected by RLS). Service-role key, Sarvam, Wispr, Groq and TTS keys live only in Supabase Edge Function secrets. Never in Dart, `--dart-define`, assets, docs, commits, or chat.
- `.env*` is gitignored except `.env.example`. Never commit `android/local.properties`, `key.properties`, keystores.
- Every table has RLS enabled in the same migration that creates it. Every `SECURITY DEFINER` function sets `search_path` and checks `auth.uid()`.
- Collect no real payment, KYC or Aadhaar data. Checkout and verification are simulated and labeled.

## Roadmap and the self-loop

See [ROADMAP.md](docs/ROADMAP.md) and the [prompt index](prompts/README.md). Phase order runs from 1 Auth and shared backend through 2 Voice Seller Studio, 3 Verification and business tools, 4 Buyer marketplace, 5 Multilingual and polish, 6 Integration and demo, 6.5 Verification and spine fixes, 7 Saathi, 8 Photo Studio, 9H Hackathon ship, 9 Post-hackathon identity and moderation, and 10 Production readiness.

Build thin end-to-end first: spine milestones S1 (typed path on real backend, end of Phase 1), S2 (same journey by voice, end of Phase 2), S3 (full demo script, Phase 6) are checked before a phase is "done". Do not finish a phase in isolation if the spine is broken.

**Slice loop** (repeat until the phase's exit criteria are all ticked):

1. Pick the next unchecked slice in the phase prompt / `docs/HANDOFF.md`. One slice = one reviewable change (about a day of human work or less).
2. State the plan in 3–6 lines in HANDOFF "In progress". Flag assumptions explicitly.
3. Implement the smallest change that meets the slice's acceptance check. Scoped edits; do not rewrite working screens or files you are not changing.
4. Add or update focused tests for the behavior you changed.
5. Run the gate. Fix failures. If the same check fails three times with different fixes, stop, write the blocker and what you tried to HANDOFF "Blocked", and move to an independent slice.
6. Update docs touched by the change (`CURRENT_STATUS.md`, `API_CONTRACTS.md`, `DATA_MODELS.md`, `SETUP.md`, as relevant). Docs must match code.
7. Commit (conventional message, one slice per commit), tick the slice in HANDOFF, go to step 1.

Stop and ask the human only for: missing credentials/accounts, a product decision listed under "Needs human" in HANDOFF, destructive or irreversible operations (dropping data, force-push, changing app id), or three failed attempts. Otherwise keep looping.

Before declaring a phase done: run the gate, run the spine check, then run `prompts/review-phase.md` (independent reviewer with fresh context), fix what it finds, and record results in HANDOFF.

## Handoff protocol (the next developer starts cold)

At the end of every working session, and after every completed slice, update `docs/HANDOFF.md`: current phase/slice, what changed (files, migrations, functions), gate result with date, what works vs what is stubbed, exact next step, open decisions under "Needs human", env/secret state ("Supabase project linked: yes/no", which secrets are set, never their values). Keep it short, current, and true. Append a dated line to the session log; do not rewrite history.

Record non-obvious choices in `docs/DECISIONS.md` (context, choice, consequence) as they are made.

## Conventions

- Dart: `flutter_lints`, trailing commas, `const` where possible, immutable contracts in `core/contracts/`. Money is integer INR. Dates stored UTC, shown local.
- Tests: unit tests for contracts and repositories, widget tests for flows (see `test/starter_test.dart`). Fake repositories/clients over network in tests; CI-style tests must pass with no keys and no network.
- SQL: numbered migrations in `supabase/migrations/`, never edit an applied migration, add a new one. Edge Functions in `supabase/functions/<name>/`, shared code in `supabase/functions/_shared/`.
- Commits: `feat|fix|docs|test|chore(scope): summary`. Branch per phase: `phase-N-short-name`.
- Verify vendor model names, endpoints and limits against the vendor's current docs before coding; the repo docs may be stale.

## Known gaps from the baseline audit

- `MarketStore.sellerName` resolves to the demo shop (`Lakshmi Pottery`). `seller_home.dart` and `sellerOrders` filter by shop name. Phase 1 should use the signed-in seller's `shopId`.
- `Order` already serializes `shopId` and `shopName`. Phase 1 must add seller ownership where needed for backend queries and keep older persisted orders readable.
- Only three categories (`pottery`, `textiles`, `decor`); extend with ARB labels (Phase 4).
- Release build still uses debug signing (`android/app/build.gradle.kts`); add a keystore before distributing (Phase 6).
- No dependency yet for Supabase, audio recording, image picking/compression, video, or HTTP. Add each in the phase that needs it and note it in DECISIONS.
- The app's `MaterialApp.title` fallback still uses inline bilingual text. Welcome screen copy comes from ARB. Migrate remaining inline copy to ARB when touching those screens.
- The local voice assistant marks recognized mutations as requiring confirmation and leaves writes simulated. Backend validation and single-use confirmations are Phase 2 work.
- See `docs/BASELINE_VALIDATION.md` for the latest gate, APK and physical device results.
