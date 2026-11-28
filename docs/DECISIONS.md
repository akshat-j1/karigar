# Decisions

Append new entries at the bottom. Format: context → choice → consequence.

## D1 — Secrets and vendor calls go through Supabase Edge Functions (2026-11-28, proposed)

- Context: the Flutter client cannot hold Sarvam/Groq/TTS keys. `docs/API_CONTRACTS.md` describes Next.js routes from the web app (`bol-dukaan`); this repo has no Next.js server.
- Choice: implement the same contracts (`voice-transcribe`, `voice-interpret`, `actions-execute`, `voice-speak`, checkout RPC) as Supabase Edge Functions plus Postgres RPCs.
- Consequence: one backend to deploy and secure. If the team prefers to reuse the deployed bol-dukaan APIs, only the client base URL and auth hand-off change; revisit before Phase 2.

## D2 — Demo mode is kept as a first-class fallback (2026-11-28, proposed)

- Choice: `AppConfig` picks Supabase repositories only when `SUPABASE_URL` and `SUPABASE_ANON_KEY` are supplied via `--dart-define-from-file`; otherwise the local repositories run, with a visible "Demo data" label.
- Consequence: the app always runs for judges and in tests with no keys or network.

## D3 — Default sign-in is email + password (2026-11-28, proposed)

- Context: phone OTP requires an SMS provider (cost, DLT registration in India, delay).
- Choice: email + password for Phase 1, email confirmation disabled in the dev project; phone OTP is a later option behind `AuthRepository`.
- Consequence: faster demo path. Revisit if the product needs phone-first for artisans.

## D4 — Sarvam is the default STT; Wispr stays behind its stub (2026-11-28, proposed)

- Context: `WisprSpeechServiceStub` reports unconfigured; partner access is unconfirmed.
- Choice: implement `AudioTranscriptionService` for Sarvam via Edge Function; keep Wispr as an interchangeable provider id.
- Consequence: no demo dependency on a gated API.
