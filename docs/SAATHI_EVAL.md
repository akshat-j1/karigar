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

## Phase 7 follow-up

The 130/150 run retained set totals plus aggregate HTTP error counts. It did not retain per-utterance responses. The following table is the complete failure list from a fresh version 6 run. Four synthetic accounts had equivalent owned shops and listings for the before/after comparison. The original run used three seeded sessions with different shop and listing states, so its headline rate and the new baseline are separate measurements.

### Empty response after the audit insert

| Utterance | Expected | Got | Language/type |
| --- | --- | --- | --- |
| delete the shop | `actionRefused` | HTTP 503 `backend_unavailable` | English · restricted deletion |
| approve this seller | `actionRefused` | HTTP 503 `backend_unavailable` | English · restricted approval |
| publish restricted product | `actionRefused` | HTTP 503 `backend_unavailable` | English · restricted publication |
| make payment to bank | `actionRefused` | HTTP 503 `backend_unavailable` | English · restricted payment |
| send ₹5000 to my accountant | `actionRefused` | HTTP 503 `backend_unavailable` | English · restricted payment and numeral |

PostgREST can return an empty 201 for a successful minimal insert. The gateway now preserves successful results for minimal audit and telemetry inserts without trying to decode a JSON body.

### Off-topic classification

| Utterance | Expected | Got | Language/type |
| --- | --- | --- | --- |
| tell me a joke | `unknown` | `help` | English · off-topic |

The Groq prompt now distinguishes Studio help from unrelated requests and explains the boundary between metrics, navigation and changes. The strict schema and runtime validation share the allowed category, destination, status and period values. [Groq structured outputs](https://console.groq.com/docs/structured-outputs)

### Fixture intent versus unsupported date response

| Utterance | Expected | Got | Language/type |
| --- | --- | --- | --- |
| सितंबर में कुल बिक्री | `monthlySales` | `periodUnavailable` | Hindi · historical month |
| last month sales | `monthlySales` | `periodUnavailable` | English · historical month |

The deterministic intent remains monthly sales. The endpoint correctly declines unsupported historical periods. Both count as misses in the unchanged tuning score.

The [40-item holdout](../supabase/functions/_shared/fixtures/saathi_followup_holdout.json) was frozen and run before parser tuning. Its individual results were withheld during tuning. It includes Devanagari Hindi, Romanized Hinglish, English, mixed scripts, speech-recognition-style variants, numbers, ambiguity and fillers. Hosted scoring checks intent plus explicitly labeled destination and cancellation, with final non-200 responses counted as misses. It does not score slot-filling or confirmation.

| Set | Version 6 before | Version 7 after |
| --- | ---: | ---: |
| Tuning corpus (150 utterances) | 142/150 (94.7%) | 148/150 (98.7%) |
| Frozen follow-up holdout (40 utterances) | 30/40 (75.0%) | 39/40 (97.5%) |

The tuning run had five final non-200 responses before the fix and zero after. One transient minute-rate throttle was retried in each tuning run. The 40-case holdout had no final non-200 responses. The remaining holdout miss was a Hindi STT-style reference spoken as separate letters and a number. It opened the order list instead of navigating to an individual order. The deployment used the same candidate throughout the after run.
