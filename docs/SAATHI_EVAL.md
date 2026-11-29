# Saathi evaluation

## Deterministic audit, 2026-11-30

| Set | Result | Scope |
| --- | --- | --- |
| 77 historical fixtures | 77/77 | Intent only. Four expectations updated to explicit restricted actions. |
| 20 independently labeled new utterances | 19/20 on first run | Intent plus applicable numbers or cancellation. Hindi, Hinglish, English, mixed script, filler words and off-topic cases. |
| Same 20 after repair | 20/20 | Regression rerun after fixing the Hindi stock quantity ending in “कर दो ना”. |
| Integrated historical set | 110/110 | Intent labels, with selected destination and transition slots. Includes 33 Phase 7c entries. |
| 20 new full-audit utterances | 19/20 first run, 20/20 after repair | Checked intent, applicable amounts, and destination or cancellation. The first run missed “अरे रहने दो भैया”. The regression accepts common trailing fillers on a cancellation. |

The expected labels are static. Historical slot, confirmation and context fields are not read by the headline intent test. Deno handler tests cover selected slots, completion, replay, correction and refusals. A passing local evaluation neither measures live Groq nor reproduces a full audio turn.

```sh
deno test --allow-read=supabase/functions supabase/functions/_shared/fixtures_test.ts
```

Fresh PostgreSQL harness results and detailed limitations are in [Phase 7 Audit](PHASE7_AUDIT.md).

## Hosted synthetic voice turns · 2026-11-30

Twenty authenticated requests traversed Sarvam STT, Groq interpretation, and Sarvam TTS on Edge Function version 6. Each turn used one correlation ID and the same locally synthesized English listing request. All 60 provider events reported success in the admin summary.

| Measurement | p50 | p95 | Mean tokens per turn |
| --- | ---: | ---: | --- |
| Sarvam STT | 138 ms | 239 ms | — |
| Groq interpretation | 586 ms | 760 ms | 473 input, 131 output |
| Sarvam TTS | 322 ms | 356 ms | — |
| Complete HTTP sequence | 1,574 ms | 2,091 ms | 604 Groq tokens total |

These timings measure the synthetic HTTP sequence including the returned audio payload. Device capture, playback startup, variable network conditions, and real Hindi audio remain pending. [Hosted verification](HOSTED_APPLY_PHASE7.md)

## Hosted typed evaluation · 2026-11-30

Each fixture was sent to the deployed `voice-interpret` endpoint under one of three synthetic seller sessions. Scoring checks the expected intent and applicable destination or cancellation in the new holdout. The three sets include deterministic routes and Groq-assisted routes. Follow-up slots and write confirmations were outside this accuracy calculation.

| Fixture set | Matched | Non-200 responses |
| --- | ---: | ---: |
| Historical set | 94/110 | 4 |
| Earlier holdout | 17/20 | 1 |
| Full-audit holdout | 19/20 | 0 |
| All evaluated requests | **130/150 (86.7%)** | **5** |

One rate-limited request was retried at the next minute boundary. The five final non-200 responses count as misses. The combined result falls short of the Phase 7 90% target.
