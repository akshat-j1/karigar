# Saathi Evaluation

## Latest deterministic run

- Fixture: `supabase/functions/_shared/fixtures/saathi_utterances.json`
- 77 utterances: Hindi, Hinglish, English, corrections, cancellations, ambiguity and off-topic prompts
- Deno: 5 tests passed, 0 failed
- Headline deterministic fixture pass: 77/77
- Live Groq run: Pending credentials/provider verification

## SQL

- Local PGlite harness: all migrations and five SQL suites passed
- Added owner-scoped read RPC and seller/ buyer isolation fixtures

## Measurements

- No real-turn telemetry exists yet. Token and latency numbers remain estimates until `ai_usage_events` is populated by real calls.
