# Apply Phase 7 to karigar-dev

**Deployed on 2026-11-30.** The owner’s Supabase CLI output confirms four database migrations and five Edge Functions deployed to `karigar-dev` (`qbascxzkjnnkxfmksliz`). The app’s ignored `.env.dev.json` points to this project. Continue with D3 for live verification.

## D0–D1 · Read-only preflight

Use Supabase CLI 3.4+ and Python 3. Sign in with a Supabase account that has access to `karigar-dev`:

```sh
supabase login
```

The script uses the CLI's saved credentials. For noninteractive use, the CLI also accepts `SUPABASE_ACCESS_TOKEN` from the shell environment. Start from the verified Phase 7 commit. The default mode links local CLI metadata, compares applied versions and migration names, prints required secret names and runs a database dry run against the explicit dev ref.

```sh
bash scripts/hosted_apply_phase7.sh --project-ref qbascxzkjnnkxfmksliz
```

```powershell
.\scripts\hosted_apply_phase7.ps1 --project-ref qbascxzkjnnkxfmksliz
```

The owner’s dry run on 2026-11-30 verified all 20 baseline migration versions and names through `20261128002000`. It listed the following four pending migrations:

| Version | Migration |
| --- | --- |
| `20261129000100` | `saathi_read_usage_audit` |
| `20261129000200` | `voice_price_actions` |
| `20261129000300` | `voice_daily_quota` |
| `20261129000400` | `saathi_khata_paid_at` |

Stop on any migration version or name mismatch. Reconcile with the project owner before preparing a corrective migration. The rollout uses Supabase migration history to apply each migration once. The Phase 7 migrations add schema, grants and constraints compatible with existing allowed actions. The khata migration backfills historical paid rows from their entry timestamps because their actual settlement dates were never recorded. Review the original version of any migration already recorded remotely.

The dry run confirmed `ACTION_HMAC_SECRET`, `SARVAM_API_KEY`, and `GROQ_API_KEY` by name. The CLI’s `production` label identifies the base branch of the explicitly selected project, `karigar-dev`. Confirm that this is the intended development target and record the previous release SHA before applying. [Supabase CLI target labels](https://supabase.com/docs/guides/local-development/local-and-hosted-projects)

## D2 · Apply and deploy

After reviewing the dry run and approving the exact list, run:

```sh
previous_commit='REPLACE_WITH_PREVIOUS_DEPLOYED_FULL_SHA'
bash scripts/hosted_apply_phase7.sh --project-ref qbascxzkjnnkxfmksliz --apply --previous-commit "$previous_commit"
```

The PowerShell launcher accepts the same arguments. The script repeats preflight, asks you to confirm the ref, and saves schema and data dumps to a private temporary directory outside the checkout. Move the backups to approved private storage. The script pushes migrations without seed, role or Vault updates, checks table RLS and RPC configuration/grants, then deploys the five functions using the existing JWT settings. Record function versions and times using `supabase functions list --remote=qbascxzkjnnkxfmksliz`. Check that the remote history matches the reviewed list.

## D3 · Live verification

- POST to each of the five function URLs without an authorization header. Record HTTP 401 or 403. After scoped demo seeding, sign in as the demo pottery seller. Call `voice-capabilities` with the authenticated session and verify the configured provider flags.

  ```sh
  for route in voice-interpret actions-execute voice-transcribe voice-speak voice-capabilities; do
    curl -sS -o /dev/null -w "$route %{http_code}\n" -X POST \
      "https://qbascxzkjnnkxfmksliz.supabase.co/functions/v1/$route"
  done
  ```
- Ask **आज कितने ऑर्डर आए?** in the typed Studio input. Compare `summary.orders` to `seller_orders_summary('today')` as that seller. Stage a price change with an existing fixture title, for example `product: <title>` and `price: 300` on separate lines. Confirm once, check the owned listing’s price, stock, product approval and audit row, and expect 409 on replay.
- Record at least 20 connected turns that invoke STT, Groq classification and TTS. Use a command requiring classification or slot extraction for the Groq leg. For API tests, generate one UUID per turn and send it as `x-voice-task-id` on all three requests. As an admin, compare `ai_task_summary` against `ai_usage_events`. Record stage latency p50 and p95 using `percentile_cont(array[0.5, 0.95]) within group (order by latency_ms)` for the demo account and test interval. Verify provider, model, audio duration, available token counts, character counts and outcome. The current phone client obtains a separate request ID per provider call.
- As a second seller, verify that the first seller’s price confirmation audit is invisible and that each seller RPC returns only the caller’s figures. An anonymous account must fail the RPC privilege checks. Run `supabase/tests/*.sql` remotely only after verifying each suite’s enclosing `begin;` and final `rollback;` and checking fixture IDs for collisions.
- Obtain approval for the existing fixture cleanup scope. Run `bash scripts/demo_karigar_dev.sh reset` then `bash scripts/demo_karigar_dev.sh status`. Verify zero demo user, shop, product and order counts and zero residues from transactional tests. Re-seed for the [phone run](DEVICE_RUN_SHEET.md) with `bash scripts/demo_karigar_dev.sh seed` and record the expected counts again.

## D4 · Rollback

Look up the full Git SHA used for the last Edge Functions deployment before Phase 7. For a manual CLI deployment, check that checkout’s Git history or ask the person who ran the release. For an automated deployment, use the source SHA in its run log. The Supabase function version identifies a deployment and is separate from the Git SHA.

The Phase 6 release `cd5fed8` has the same function sources and Supabase configuration as `407b3fb3255f9874636b49c951793524637ffc2c`. This is the closest clean pre-Phase 7 candidate found in Git. Its match to the previous hosted deployment remains unverified. Record the confirmed full SHA here when the release record is available. For future deployments, record `git rev-parse HEAD` before deploying from a clean checkout.

If a rollback is needed, create a separate checkout of the confirmed commit and inspect the function sources and configuration there before redeploying them.

```sh
previous_commit='REPLACE_WITH_CONFIRMED_PREVIOUS_FULL_SHA'
rollback_dir="$(mktemp -d /tmp/karigar-phase7-rollback.XXXXXXXX)"
git worktree add --detach "$rollback_dir" "$previous_commit" &&
cd "$rollback_dir" &&
supabase functions deploy voice-interpret actions-execute voice-transcribe voice-speak voice-capabilities --remote=qbascxzkjnnkxfmksliz --use-api
```

Resolve database issues with a forward corrective migration. Restore a backup only with explicit owner approval and a reviewed restore scope.

## D5 · Results

| Stage | Status | Evidence |
| --- | --- | --- |
| D0 target and access | Verified in owner terminal | Supabase CLI linked `karigar-dev` at `qbascxzkjnnkxfmksliz`, matching the app host. |
| D1 history, secret names, backup and dry run | Complete | The owner verified 20 baseline migration versions and names, four pending migrations, and all three required secret names. The CLI wrote schema and data backups to `/tmp/karigar-phase7-backup.8rIMQQIZ/` before applying. |
| D2 migrations and Edge deploy | Applied | The owner’s CLI reported migrations `20261129000100` through `20261129000400` applied and `voice-interpret`, `actions-execute`, `voice-transcribe`, `voice-speak`, and `voice-capabilities` deployed. Hosted catalog verification and exact function versions are pending. |
| D3 auth, SQL, price, replay, telemetry and isolation | Pending | Record HTTP codes, SQL outcomes, latency p50/p95 and post-cleanup counts. |
| D4 rollback | Candidate recorded | The Phase 6 function source is available in Git. The exact previous hosted SHA still needs a release record. |
| D5 device and handoff | Pending | Record operator, date, ref and deployed commit in [HANDOFF.md](HANDOFF.md). |
