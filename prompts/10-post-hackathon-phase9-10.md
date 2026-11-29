# DEFERRED — Run only after the hackathon submission

Two prompts: Phase 9 (authentication, verification, moderation) and Phase 10 (production readiness). Same rules as `CLAUDE.md`. Do not run before submitting.

---

## Phase 9 — Authentication, seller verification, moderation

Branch: `phase-9-trust`. Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/SECURITY.md`, migrations `*seller_verification*`, `*admin_moderation*`, `*seller_review_and_stock_guards*`.

Constraints: seller approval and product approval stay independent and enforced in SQL; AI moderation assists admins and is never the sole decision-maker; automatic removals are reversible; collect no real KYC/Aadhaar without a separate compliance decision; private documents (if ever collected) in private storage, never public; no new paid service (SMS/OTP, moderation APIs) without human approval.

Slices:
1. **Auth upgrade.** Account recovery, persistent sessions, proper logout, mode switching. Evaluate phone OTP (providers, India DLT/SMS cost, abuse/rate limits, Supabase phone auth support) → write a decision in `docs/DECISIONS.md` with costs; implement only if approved; email auth must keep working.
2. **Seller verification.** Statuses `pending → approved / rejected / suspended` with reasons, history in `moderation_events`, seller-visible plain-language reason + resubmit path.
3. **Category rules.** Single source of truth for allowed vs prohibited/restricted categories (weapons, medicines, counterfeit brands, precious-metal jewellery, regulated food/cosmetics, illegal, IP-violating); enforced in SQL on submit.
4. **Product moderation pipeline.** On submit: rule checks on text/category (deterministic) + optional model check on text/image (Edge Function, schema-validated, logged to `ai_usage_events`) → outcomes `reject_clear` / `needs_review` / `ok_pending_admin`. Nothing publishes without admin approval. Admin queue shows AI reasons + confidence.
5. **Reports and appeals.** Buyer reports a listing; admin can suspend; seller sees reason and can appeal; admin can reverse; full audit trail.
6. **Optional public location.** Seller explicitly opts in per shop (city-level default, exact address only if chosen); never auto-publish; RLS + tests that private location never leaves the owner/admin views.
7. **Tests + review.** SQL suites as anonymous / buyer / seller / other seller / admin; `prompts/review-phase.md` in a fresh session.

Exit: gate green; privacy tests pass; moderation reversible; HANDOFF updated.

---

## Phase 10 — Production readiness and scaling

Branch: `phase-10-prod`. Read `CLAUDE.md`, `docs/HANDOFF.md`, `docs/SECURITY.md`, `docs/SETUP.md`, `ai_usage_events` data.

Slices:
1. **Production Supabase project** separate from `karigar-dev`: migrations, secrets, backups, PITR decision, region (Mumbai), staging vs prod config, `.env.prod.json` handling.
2. **Cost and quota controls from real data.** Use measured `ai_usage_events` to compute cost per completed task and per active seller per day; set per-user and global quotas, circuit breakers on provider errors, budget alerts; update the cost model in docs with measured numbers.
3. **Reliability.** Timeouts, retries with backoff, idempotency keys on every write, provider fallbacks (STT/TTS/LLM interface switch), queue/background processing for photo analysis and moderation, graceful degradation to Simple Mode.
4. **Observability.** Structured logs, error tracking, latency dashboards (p50/p95 per stage), alerts on provider failure rate, audit-log retention policy.
5. **Database performance.** Indexes from real queries (`EXPLAIN`), pagination on feeds/orders, load test the catalog and `place_order` for stock races; confirm no oversell under concurrency.
6. **Security review.** Full RLS/RPC/Edge walkthrough per role, dependency audit, secrets rotation, storage policies, abuse/rate-limit tests, privacy review of location and documents.
7. **Real payments plan.** Choose a gateway (e.g. Cashfree — we have prior context from the Cashfree × Sarvam buildathon) → write the integration plan: orders↔payments state machine, webhooks with signature verification, refunds, seller payouts/settlement, reconciliation; implement behind a feature flag; keep demo checkout labelled until live.
8. **Android release.** Production keystore (backed up outside git), Play Console listing, ProGuard/R8 check, app-size and cold-start profiling on mid-range devices, crash-free testing.
9. **Accessibility + language QA.** TalkBack, 1.3×–2.0× text, offline modes; native-speaker review of Hindi and Marathi strings; Marathi voice only if STT/TTS verified.
10. **Wispr / Azure evaluation.** Only if real, supported APIs exist: implement adapters behind the existing interfaces; compare accuracy on the Saathi eval set, latency, cost; switch by config; don't claim support until tested.

Exit: prod project live and monitored; quotas and alerts active; payments plan approved; release candidate tested on ≥ 2 real devices; `prompts/review-phase.md` clean.
