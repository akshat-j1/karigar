# Karigar (कारीगर)

**A voice-first marketplace where Indian artisans run their whole shop by talking.**

Karigar lets a potter, weaver or small seller create a shop, list products, update prices and stock, and check orders, sales and khata **in Hindi, Hinglish or English** through an AI assistant called **Saathi (साथी)**. Typing is always available, but never required. Buyers get a modern, Pinterest-style marketplace to discover and order handmade products.

> Built for the **Scaler × Wispr Flow "Build for Bharat"** hackathon, Round 2 (voice-first prototype) · Theme: **Livelihoods and small business** · Team **Mythos**

| | |
|---|---|
| 📱 Android APK | <img width="1171" height="718" alt="WhatsApp Image 2026-11-30 at 15 27 27" src="https://github.com/user-attachments/assets/ff118d5e-0da3-46f5-a44b-945f6c7c59c6" />
 |
| 🌐 Try it in the browser | https://karigar-latest.onrender.com/ |
| 🎬 Demo video (90 s) | https://youtube.com/shorts/xPb9bDOsMaU?si=5gfqur4cNKVeGqgF |
| 💻 Source | https://github.com/akshat-j1/karigar |

---

## Contents
1. [The problem](#1-the-problem)
2. [What Karigar does](#2-what-karigar-does)
3. [Saathi, the voice agent](#3-saathi-the-voice-agent)
4. [Demo flow](#4-demo-flow-the-core-journey)
5. [Architecture](#5-architecture)
6. [Safety model](#6-safety-model-the-ai-never-acts-alone)
7. [Measured results](#7-measured-results)
8. [Honest limits](#8-honest-limits-what-is-real-and-what-is-simulated)
9. [Run it](#9-run-it)
10. [Project structure](#10-project-structure)
11. [Testing](#11-testing)
12. [Roadmap](#12-roadmap)
13. [Docs](#13-documentation)
14. [Team and credits](#14-team-and-credits)

---

## 1. The problem
Millions of artisans and micro-sellers do real business but struggle with English-first, form-heavy dashboards. Many find typing slow and menus confusing, so they stay dependent on middlemen or paper registers (khata). The task that matters most to them (*"how many orders came today? change this price, mark this sold out"*) is something they can already **say** in a sentence.

## 2. What Karigar does

### Seller Studio (voice-first)
- Create a shop and add products through a short spoken conversation.
- Edit prices, update stock, edit the shop name, delete unpublished drafts.
- Ask: today's orders, monthly sales, money received vs outstanding, low stock, top products.
- Manage khata (credit/payment entries) by voice.
- Navigate the whole seller area by voice: "ऑर्डर खोलो", "वापस जाओ".
- Photo coaching on product pictures (private storage, EXIF stripped, size-capped).
- Admin approval for sellers and for products, as two independent checks.

### Buyer Mode (marketplace)
- Masonry product feed, search, category filters, saved items.
- Product details with image carousel, stock status and craft story.
- Artisan storefronts with follow/unfollow and shop stories.
- Multi-shop cart, **simulated** checkout, order history and receipts.

### Languages
English and Hindi (full UI, voice and spoken replies). Marathi is a **beta UI** with typed input only.

## 3. Saathi, the voice agent
Saathi is a controlled assistant, not a free-roaming chatbot.

- Understands natural Hindi, Hinglish and English, including number words ("दो सौ पचास"), corrections ("नहीं, पच्चीस रुपये") and cancellation ("रहने दो").
- Keeps context within a task and asks for missing details one at a time.
- Answers business questions **from SQL**, never from the model's memory.
- Two input paths into the **same** safe pipeline:
  - **Mic** for Saathi voice input.
  - **Dictate with Wispr Flow** opens a text field that also accepts keyboard input. [Dictation details](#8-honest-limits-what-is-real-and-what-is-simulated)
- Replies in text and can read them aloud.

**Example**

> **Seller:** साथी, नया प्रोडक्ट जोड़ना है।
> **Saathi:** ज़रूर, क्या प्रोडक्ट है?
> **Seller:** हाथ से बनाया हुआ नीला कटोरा।
> **Saathi:** उसकी कीमत कितनी रखनी है?
> **Seller:** 250 रुपये, और मेरे पास पाँच हैं।
> **Saathi:** ठीक है। पाँच नीले कटोरे, ₹250 प्रति पीस। क्या मैं इसे जोड़ दूँ? *(confirmation card)*

## 4. Demo flow (the core journey)
1. Seller speaks in Hindi → Saathi stages a shop and a product → seller **confirms**.
2. Admin approves the seller and, separately, the product.
3. The product appears in the buyer feed.
4. Buyer adds it to the cart and places a **demo** order.
5. Seller asks **"आज कितने ऑर्डर आए?"** and Saathi answers with the real count from the database.
6. Seller says a price change; Saathi stages it; seller confirms; stock and approval state stay unchanged.

The step-by-step script is in [`docs/DEMO_GUIDE.md`](docs/DEMO_GUIDE.md); the phone checklist is in [`docs/SAATHI_DEVICE_SCRIPT.md`](docs/SAATHI_DEVICE_SCRIPT.md).

## 5. Architecture

```mermaid
flowchart LR
  subgraph Phone["Flutter app (Android / Web)"]
    UI["Buyer Mode + Seller Studio"]
    Mic["Mic / dictation field"]
  end
  subgraph Supabase["Supabase"]
    Auth["Auth"]
    DB[("Postgres + RLS")]
    Store[("Private storage")]
    subgraph Edge["Edge Functions"]
      STT["voice-transcribe"]
      INT["voice-interpret"]
      EXE["actions-execute"]
      TTS["voice-speak"]
      CAP["voice-capabilities"]
    end
  end
  Mic -->|audio| STT -->|transcript| INT
  Mic -->|typed / Flow text| INT
  INT -->|Groq gpt-oss-120b| EXE
  EXE -->|signed single-use confirmation| DB
  INT -->|read RPCs| DB
  INT --> TTS -->|spoken reply| UI
  UI --> Auth
  UI --> Store
```

| Layer | Technology |
|---|---|
| Client | Flutter / Dart (Android + Web), single `MarketStore` over repository interfaces |
| Backend | Supabase: Auth, Postgres with Row-Level Security, private Storage, Edge Functions (Deno) |
| Speech-to-text | Server-configured transcription with device fallback |
| Language understanding | Groq `openai/gpt-oss-120b`, with a deterministic rule fallback |
| Text-to-speech | Server-configured synthesis with device fallback |
| Providers | Behind interfaces and server config; Wispr and Azure exist only as "unconfigured" stubs |

Details: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) · [`docs/VOICE_ARCHITECTURE.md`](docs/VOICE_ARCHITECTURE.md) · [`docs/API_CONTRACTS.md`](docs/API_CONTRACTS.md) · [`docs/DATA_MODELS.md`](docs/DATA_MODELS.md)

## 6. Safety model: the AI never acts alone
- **Fixed action registry.** The model picks from an allowlist of typed actions; it never writes SQL or touches tables.
- **Every write is confirmed.** Create/edit products, price, stock, khata, shop edits and draft deletes are staged, shown to the seller, and executed only after confirmation through a **signed, single-use** token that is bound to the user and the exact payload.
- **Numbers come from SQL.** Sales, orders, stock and earnings are computed by owner-scoped database functions; a guardrail rejects any reply containing a number that is not in the tool result.
- **Spoken amounts are bounds-checked** (₹1 to ₹10,000,000) and reconciled against the raw transcript.
- **Forbidden for the AI, always:** deleting a shop, payments, approving sellers, publishing restricted products. These are refused and logged.
- **Authorization lives in the database.** Seller approval and product approval are independent and enforced with RLS and `SECURITY DEFINER` functions that check `auth.uid()`. Voice navigation uses an allowlist of destinations, and admin screens are unreachable for non-admins.
- **Audit trail.** Executed and refused writes are recorded in `saathi_audit_log`; every provider call is recorded in `ai_usage_events` (stage, provider, model, tokens, latency).
- **Rate limits and a daily quota** (120 attempts per user per day).
- **Secrets stay on the server.** The app contains only the public Supabase URL and anon key. Speech, Groq, and signing credentials live in Edge Function secrets.
- Typed input and an editable transcript are always available.

See [`docs/SECURITY.md`](docs/SECURITY.md).

## 7. Measured results
Measured against the hosted `karigar-dev` project (Supabase Edge Functions version 7), Nov 2026. Raw numbers and method are in [`docs/SAATHI_EVAL.md`](docs/SAATHI_EVAL.md).

| Metric | Result |
|---|---|
| Intent accuracy, 150-utterance tuning corpus (Hindi, Hinglish, English, corrections, ambiguity, refusals) | **98.7%** (148/150) after fixes; 94.7% before |
| Intent accuracy, 40 untouched utterances, **before** any tuning on them | **75.0%** (30/40). This is our honest generalisation estimate; after fixes they score 97.5%, but they are no longer held out |
| Server latency, 20 synthetic typed turns | **1.57 s p50 / 2.09 s p95** (HTTP only; excludes recording, upload and speech playback) |
| LLM tokens per turn (mean, 20 turns) | **≈ 604** |
| Automated tests | 89 Flutter · 22 Deno · 7 SQL/RLS suites · 28 migrations |

Real-phone latency, microphone accuracy in noisy rooms, and speaker playback are logged in [`docs/DEVICE_TEST_LOG.md`](docs/DEVICE_TEST_LOG.md) and are only marked passed after a human runs them on hardware.

## 8. Honest limits: what is real and what is simulated
- **Payments are simulated.** Checkout says *"Demo checkout — no real payment collected"* and records a simulated payment. No real money moves.
- **No real KYC.** Seller verification collects craft/city metadata only; no Aadhaar/PAN or identity documents.
- **Marathi** is a beta UI with typed input only; voice is disabled for it.
- **Wispr Flow** is supported **as a dictation input method** into Saathi's text field. We do **not** use a Wispr transcription API (none is available to us). Flow on Android runs as a floating overlay and needs Android 13+ plus Accessibility and overlay permissions; its Hindi (Devanagari) and Hinglish modes are mutually exclusive. The app records the path as `typed_or_flow` and cannot tell Flow from keyboard typing.
- **Azure TTS** is not integrated.
- **Historical periods** (e.g. "last month's sales") are politely declined; "this month" and "today" are supported.
- **Seller-dialog voice coverage** is partial: voice works on the main seller flows and navigation, not inside every dialog.
- **AI photo studio** (photo analysis, auto titles, enhancement) is on the roadmap; today only photo coaching and safe upload exist.
- Demo data is labelled and uses `@demo.karigar.example.com` accounts.
- Device verification is limited to what is recorded in the device log.

## 9. Run it

### Prerequisites
Flutter 3.50.1 (stable) with Dart ≥ 3.14, Chrome for web, Android Studio + SDK for Android, optionally [Deno](https://deno.com) for Edge Function tests.

```sh
flutter doctor -v
flutter pub get
```

### Fastest: demo mode, no keys, no backend
```sh
flutter run -d chrome
```
Demo mode uses local sample data (clearly labelled) and a deterministic local assistant.

### With Docker (one command)
Run this from the repository root with Docker Compose installed.

```sh
docker compose up --build
```

Open [Karigar at 127.0.0.1:8080](http://127.0.0.1:8080) to use Demo Mode. Docker builds the Flutter web app inside the image.

For optional configuration, copy [`.env.example`](.env.example) to `.env`. Set `KARIGAR_PORT` to use a different local port, or set the public `SUPABASE_URL` and `SUPABASE_ANON_KEY` for a hosted backend. Run the same command to rebuild after changing the public configuration.

### Against the hosted dev backend
Create `.env.dev.json` (gitignored) with only the **public** values:
```json
{ "SUPABASE_URL": "https://<project>.supabase.co", "SUPABASE_ANON_KEY": "<public anon key>" }
```
```sh
flutter run -d chrome --dart-define-from-file=.env.dev.json
flutter run -d <android-device-id> --dart-define-from-file=.env.dev.json
flutter build apk --debug --dart-define-from-file=.env.dev.json
```
Sign in with a test account, or tap **Continue in demo mode**. A fresh demo install opens on the Buyer Marketplace; use **Creator Hub** to reach Seller Studio.

### On a real phone
- Wireless (no cable): `.\scripts\run_wireless_android.ps1` ([guide](docs/WIRELESS_ANDROID_TESTING.md))
- QR preview (Windows): `.\scripts\run_mobile_preview.ps1` ([guide](docs/MOBILE_PREVIEW_QR.md))
- USB: [`docs/ANDROID_DEVICE_TESTING.md`](docs/ANDROID_DEVICE_TESTING.md)

### Demo data (maintainers)
```sh
./scripts/demo_karigar_dev.sh reset && ./scripts/demo_karigar_dev.sh seed
```
Touches only `@demo.karigar.example.com` fixtures. Needs the maintainer's own Supabase CLI access token in their shell (never in files).

### Backend (maintainers)
Migrations live in `supabase/migrations/` (never edit an applied one; add a new file). Edge Function secrets (`SARVAM_API_KEY`, `GROQ_API_KEY`, the confirmation-signing secret) are set in Supabase, never in the app. See [`docs/SETUP.md`](docs/SETUP.md) and [`docs/HOSTED_APPLY_PHASE7.md`](docs/HOSTED_APPLY_PHASE7.md).

## 10. Project structure
```
lib/
  main.dart
  l10n/                      # ARB files (en, hi, mr) + generated localizations
  src/
    core/                    # contracts, repository interfaces, MarketStore, theme, shared widgets
    features/
      buyer/                 # feed, product detail, shops, cart, receipts
      seller/                # Seller Studio, business tools, admin queues, voice confirmation
      auth/                  # email auth, demo entry
      backend/               # local (demo) and supabase repository implementations, voice adapters
supabase/
  migrations/                # numbered SQL migrations (RLS in the same migration as each table)
  functions/                 # voice-transcribe, voice-interpret, actions-execute, voice-speak, voice-capabilities
  tests/                     # SQL/RLS suites
test/                        # Flutter unit and widget tests
scripts/                     # demo seed/reset, wireless Android, QR preview, SQL verification
docs/                        # architecture, security, voice, eval, runbooks, device scripts
prompts/                     # phase prompts used to build the app with coding agents
```

## 11. Testing
```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
deno test --no-check supabase/functions
deno check supabase/functions/*/*.ts
node scripts/verify_phase7_sql.mjs      # applies all migrations + runs every SQL/RLS suite locally
```
A change is "done" only when this gate is green. Automated tests run with no keys and no network (fakes). Live-provider evaluation is opt-in and recorded in `docs/SAATHI_EVAL.md`.

## 12. Roadmap
| Phase | Focus | Status |
|---|---|---|
| 1–6 | Backend, auth, voice Seller Studio, business tools, buyer marketplace, localization, integration | Done |
| 6.5 | Audit and fixes of the existing app | Done |
| 7 | Saathi: conversation, real-data answers, confirmed actions, audit and usage logs, Wispr Flow input, voice navigation | Done, device verification in progress |
| 8 | AI product photo studio (analysis, titles/descriptions, safe enhancement) | Planned |
| 9 | Phone-OTP auth, stronger seller verification, AI-assisted moderation, reports and appeals, optional public shop location | Planned |
| 10 | Production project, quotas from real usage, monitoring, real payments and payouts, Play Store release | Planned |

## 13. Documentation
[Product spec](docs/PRODUCT_SPEC.md) · [Architecture](docs/ARCHITECTURE.md) · [Voice architecture](docs/VOICE_ARCHITECTURE.md) · [Saathi spec](docs/SAATHI_SPEC.md) · [Saathi evaluation](docs/SAATHI_EVAL.md) · [Phase 7 audit](docs/PHASE7_AUDIT.md) · [Security](docs/SECURITY.md) · [Seller completeness](docs/SELLER_COMPLETENESS.md) · [Demo guide](docs/DEMO_GUIDE.md) · [Device test log](docs/DEVICE_TEST_LOG.md) · [Decisions](docs/DECISIONS.md) · [Handoff](docs/HANDOFF.md) · [Setup](docs/SETUP.md) · [Image credits](docs/IMAGE_CREDITS.md)

## 14. Team and credits
**Team Mythos**: Aryan Raj, Akshat, `TODO: add third member`.

Built with Flutter, Supabase, and Groq, with support for Wispr Flow dictation. Developed with AI coding agents under human review. [Product image credits](docs/IMAGE_CREDITS.md)

`TODO: add a LICENSE file and state it here.`
