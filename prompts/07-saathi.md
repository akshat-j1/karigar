# Phase 7 — Saathi (साथी), the conversational seller agent  [HIGHEST PRIORITY]

Environment note: the sandbox cannot write the Flutter SDK cache and cannot reach karigar-dev. Do NOT stop on that.
Run slices that are verifiable with Deno and the SQL harness first (07-saathi S1, S3, S5, S6, plus the intents.ts / voice-interpret changes in S4 and 07c N2). For Dart changes, write the code and tests, then list them in HANDOFF under "Needs human gate run". I run `flutter analyze` and `flutter test` locally and paste the output back.
Priority within Phase 7 is the 6.5 audit finding: voice price edits recognize the intent but never stage a write. Fix that first (S4c), because it is on the demo flow.

Branch: `phase-7-saathi`. Precondition: Phase 6.5 done (read `docs/FEATURE_AUDIT.md`; it tells you what already works — do not rebuild it). Read `CLAUDE.md`, `AGENTS.md`, `docs/HANDOFF.md`, `docs/VOICE_ARCHITECTURE.md`, `docs/API_CONTRACTS.md`, `supabase/functions/_shared/intents.ts`, `supabase/functions/voice-interpret/handler.ts`. Follow the slice loop in `CLAUDE.md`. Verify vendor model names/endpoints/limits against current vendor docs before coding.

## Goal
A seller can create a shop, add a product, change price/stock, and ask about orders/sales/money/low stock **by talking in Hindi, Hinglish or English with minimal typing**, in a natural multi-turn conversation with corrections. Saathi never has unrestricted autonomy: it proposes, the seller confirms, the server validates.

## Hard constraints (from the product vision)
- Extend the existing pipeline (`voice-transcribe` → `voice-interpret` → `actions-execute` → `voice-speak`, `pending_actions`, HMAC single-use confirmation, `SpokenAmountGuardrail`). Do not replace it. Demo mode with zero keys must keep working.
- **Controlled actions only.** The LLM chooses from a fixed registry of tools with typed args; it never writes SQL and never touches tables. Every write needs seller confirmation, executes via a server-validated RPC, and is audit-logged.
- **Numbers come from SQL, never from the LLM.** Sales, orders, stock, earnings are computed by RPCs; the LLM only phrases the returned JSON. Keep *total orders*, *sales value*, *money received*, *outstanding* and *profit* distinct; never call sales "profit" (we don't track costs).
- Keys stay in Edge Function secrets. Providers stay behind interfaces (no Sarvam/Groq names in business logic).
- Typed/touch fallback and editable transcript always available. Marathi stays Beta/typed-only.
- UI strings in ARB (`en`, `hi`, same keys). No new inline bilingual strings.
- Money is integer INR. No new paid service without asking.

## Slices (one commit each; gate green before ticking)

**Slice 0 (time-box 30 min).** 12 Flutter tests fail on main as well as on the formatting-only commit `edbdb69`, for example `baseline_ui_test.dart:116`, where `find.text('All crafts')` leads to `Bad state: No element`.
Run `flutter test --reporter failures-only`, group failures by root cause, and fix the cause. Prefer robust test interactions, such as scrolling a chip into view or providing an appropriate test surface. Fix the app when the failure exposes a product defect. Do not delete or skip tests. Record before and after counts in HANDOFF, then continue with the Phase 7 feature slices.

**S1. Gap spec + utterance eval set.** Write `docs/SAATHI_SPEC.md` (≤ 2 pages): target capability table vs current (from FEATURE_AUDIT). Create `supabase/functions/_shared/fixtures/saathi_utterances.json` with ≥ 60 labelled utterances (Devanagari Hindi, romanized Hinglish, English; with number words like "दो सौ पचास", corrections like "नहीं, पच्चीस रुपये", cancellations "रहने दो", ambiguous product names, off-topic). Each: `{text, context, expected_intent, expected_slots, expected_needs_confirmation}`. Add a Deno test that runs the deterministic path against it and reports a pass-rate table; a live-Groq run is opt-in via env var and records results to `docs/SAATHI_EVAL.md`. Target ≥ 90 % on deterministic+LLM combined for the headline journeys.

**S2. Saathi identity + session memory.** Name the assistant "Saathi / साथी" in UI (mic button, sheet title, TTS greeting, ARB keys). Extend the rotating `conversationToken` so one session carries *task state* (current task, filled slots, last N=4 turns summarized) across turns and across intents (e.g. after creating a product, "इसकी कीमत 300 कर दो" resolves "इसकी" to that product). Cap history sent to the LLM (cost control): task summary + last 4 turns only. Handle: cancel ("रहने दो"), undo-last-slot, "फिर से बोलो", topic switch mid-task (ask before discarding).

**S3. Read tools on real data (no confirmation needed).** New migration + SECURITY DEFINER RPCs (set `search_path`, check `auth.uid()`, seller sees only own shop): `seller_orders_summary(period)`, `seller_sales_summary(period)` (orders count, sales value), `seller_money_summary(period)` (received vs outstanding via payments/khata), `seller_low_stock(threshold)`, `seller_top_products(period, n)`. Add matching intents/tools in `intents.ts` + `voice-interpret`. Reply text is generated from tool JSON; add a guardrail that rejects any reply containing a number not present in the tool result (fall back to a templated reply). SQL tests as seller A, seller B (must see nothing of A), buyer, anonymous.

**S4. Complete the write journeys.** Using the existing confirm flow: (a) `createShop` slot-filling one question at a time (name, category, description, city) with read-back; (b) `createProduct` (title, price, quantity, category, then photo step handoff to the existing photo dialog); (c) `updateProductPrice` — fix if it is not executable end to end (audit flagged it missing from `MutationIntent`); (d) `updateStock`; (e) `editShopName` (new, confirm); (f) khata add/payment (existing). Product reference resolution: fuzzy match against the seller's own products; if ambiguous or none, Saathi asks "कौन सा — नीला कटोरा या हरा कटोरा?" instead of guessing. Extend categories beyond 3 only to the allowed list in the product doc §7 (pottery, handloom/textiles, décor, paintings/art, bags & accessories, traditional crafts) with ARB labels; prohibited/uncertain categories → product saved as draft flagged for manual review, never auto-published.

**S5. Action registry + audit log.** Single server-side registry mapping every tool → permission class: `auto` (reads/suggestions), `confirm` (product/price/stock/khata/order status), `verify` (sensitive account changes: reject for now with a clear message), `never` (delete shop, payments, publishing restricted products, approving sellers — always refused with an explanation). Enforce in `actions-execute`/RPC, not in Dart. New table `saathi_audit_log` (user_id, task_id, tool, payload_hash, outcome, error_code, created_at) with RLS (owner read, no client write). Tests: each class, each role.

**S6. Usage, latency, cost tracking.** Table `ai_usage_events` (user_id, task_id, stage `stt|llm|tts|vision`, provider, model, input_tokens, output_tokens, audio_seconds, chars, latency_ms, ok, created_at), written server-side by each function (RLS: no client access; admin-only summary RPC). `ai_task_summary(task_id)` and a debug-only screen/section in the admin page showing per-completed-task tokens + latency + p50/p95. Replace the illustrative "5,750 tokens/5 turns" in docs with **measured** numbers once you have ≥ 20 real turns; until then label them estimates. Keep existing rate limits; add a per-user daily AI quota with a friendly localized message.

**S7. Latency pass.** Measure end-to-end (mic release → first spoken word). Target p50 < 4 s on a normal mobile network. Options in order: parallelize independent calls, trim prompt, skip TTS for replies > ~200 chars (show text instead), start TTS only after confirmation text is final, short fixed Hindi acknowledgements for common turns. Record before/after in `docs/SAATHI_EVAL.md`.

**S8. Provider switching.** Verify STT/TTS/LLM are behind provider interfaces selected by Edge Function config (`STT_PROVIDER=sarvam|wispr|stub`, `TTS_PROVIDER=sarvam|azure|none`, `LLM_PROVIDER=groq`). Wispr and Azure adapters may exist only as stubs that report "unconfigured" — do NOT claim they work and do NOT block on them. Document in `docs/VOICE_ARCHITECTURE.md`.

**S9. Failure handling.** Empty/low-confidence transcript → ask to repeat or type; provider 5xx/timeouts → one retry then Simple Mode with typed path; no network → clear localized message, nothing written; duplicate confirm → idempotent. Each failure has a widget test with fakes.

**S10. Journey tests.** Automated (fakes, offline) multi-turn tests for: (1) create shop by voice with a mid-way correction; (2) add product with price+quantity, photo step, draft read-back, confirm; (3) "अब सिर्फ चार पीस बचे हैं" → ambiguity question → stock updated; (4) "आज कितने ऑर्डर आए?" and "इस महीने कितनी बिक्री हुई?" with seeded data; (5) a refused `never` action. Plus `docs/SAATHI_DEVICE_SCRIPT.md`: the exact Hindi utterances for the human to speak on a real phone, expected Saathi replies, and a results table (leave Pending).

## Exit criteria
- [ ] Gate green (format, analyze, flutter test, deno test, SQL suites) — real output in HANDOFF.
- [ ] S1 eval ≥ 90 % on headline journeys; results in `docs/SAATHI_EVAL.md`.
- [ ] Every Saathi write: confirmed, single-use, bounds-checked, audit-logged, typed path exists.
- [ ] Read answers are SQL-derived; number guardrail tested.
- [ ] `ai_usage_events` populated by real calls; measured p50/p95 recorded.
- [ ] `prompts/review-phase.md` run in a fresh session; blockers fixed.
- [ ] Device script written; device results honestly Pending until a human runs it.

Self-loop rules as in `CLAUDE.md`: stop only for missing credentials, destructive operations, product decisions in HANDOFF "Needs human", or three failed attempts; otherwise keep looping. If time-boxed, do S1–S6 first, then S9, then S7, S8, S10.
