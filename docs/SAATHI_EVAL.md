# Saathi evaluation

## Deterministic audit, 2026-11-30

| Set | Result | Scope |
| --- | --- | --- |
| 77 historical fixtures | 77/77 | Intent only. Four expectations updated to explicit restricted actions. |
| 20 independently labeled new utterances | 19/20 on first run | Intent plus applicable numbers or cancellation. Hindi, Hinglish, English, mixed script, filler words and off-topic cases. |
| Same 20 after repair | 20/20 | Regression rerun after fixing the Hindi stock quantity ending in “कर दो ना”. |

The expected labels are static. Historical slot, confirmation and context fields are not read by the headline intent test. Deno handler tests cover selected slots, completion, replay, correction and refusals. A passing local evaluation neither measures live Groq nor reproduces a full audio turn.

```sh
deno test --allow-read=supabase/functions supabase/functions/_shared/fixtures_test.ts
```

Fresh PostgreSQL harness results and detailed limitations are in [Phase 7 Audit](PHASE7_AUDIT.md). Real-call latency and usage are pending the [hosted checks](HOSTED_APPLY_PHASE7.md).
