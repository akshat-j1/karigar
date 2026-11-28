# Independent phase review

Run in a fresh session (or a subagent) that has not seen the implementation. You are a skeptical reviewer. Do not fix anything yet; report.

1. Read `CLAUDE.md`, `AGENTS.md`, `docs/HANDOFF.md`, and the current phase prompt's exit criteria.
2. `git diff main...HEAD --stat`, then read the changes. Run the gate yourself.
3. Check each, citing file and line for any failure:
   - Every exit criterion is actually met (run or inspect, not trust HANDOFF).
   - Architecture rules in `CLAUDE.md` hold (layer boundaries, repository swap, demo mode intact, mode vs authorization).
   - Seller approval and product approval are independent and enforced in SQL, not only Dart.
   - Every new table has RLS; every `SECURITY DEFINER` function sets `search_path` and checks `auth.uid()`.
   - Mutating voice actions are confirmed, single-use, bounds-checked, with a typed path.
   - No secrets: `git diff main...HEAD | grep -iE 'service_role|secret|api[_-]?key|sk-|gsk_|bearer'` and review hits.
   - Simulated data and payments are labeled.
   - Tests cover the changed behavior, run offline, and fail when the behavior breaks.
   - Docs match code (`API_CONTRACTS.md`, `DATA_MODELS.md`, `SETUP.md`, `CURRENT_STATUS.md`).
4. Report findings ranked: blocker / should fix / nit, each with evidence and a suggested fix, plus a verdict: phase done or not.
