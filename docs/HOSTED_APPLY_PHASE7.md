# Apply Phase 7 to karigar-dev

## Bug-fix pack rollout · 2026-12-01 · Needs human

The audited backend source is `7a5ccfe2ff2ac02e3c98e45de224fbb4bbe58f04`. It includes `voice-interpret`, the shared intent and pending-action modules, and migration `20261201000200_voice_shop_details.sql`. Deploy both `voice-interpret` and `actions-execute`, which imports the changed shared modules. Merge or publish the audited commits through the repository owner's review before rollout. [Audit findings](AUDIT_BUGFIX_PACK.md)

Use the owner's authenticated shell and approved dev project. Keep tokens and database credentials out of files and terminal history. Record the previous deployed source SHA and confirm the candidate checkout before starting.

```sh
git rev-parse HEAD
ref=qbascxzkjnnkxfmksliz
supabase migration list --remote="$ref"
umask 077
backup_dir="$(mktemp -d /tmp/karigar-bugfix-backup.XXXXXXXX)"
supabase db dump --remote="$ref" --file "$backup_dir/schema.sql"
supabase db dump --remote="$ref" --data-only --file "$backup_dir/data.sql"
test -s "$backup_dir/schema.sql" && test -s "$backup_dir/data.sql"
supabase db push --remote="$ref" --dry-run --skip-vault
```

If the remote history ends at `20261130000400`, the dry run should list only `20261201000200_voice_shop_details.sql`. Resolve differences with the owner first. The migration repeatably redefines `public.execute_voice_action(uuid, boolean, text)` using `CREATE OR REPLACE FUNCTION`. The local SQL gate exercised prior write branches and the new city/craft assertion. After approval of the exact dry run and backups:

```sh
supabase db push --remote="$ref" --skip-vault
supabase migration list --remote="$ref"
supabase functions deploy voice-interpret --remote="$ref" --use-api
supabase functions deploy actions-execute --remote="$ref" --use-api
supabase functions list --remote="$ref"
```

1. POST to both changed routes without an auth header and record HTTP 401 or 403. As an authenticated seeded seller, ask `आज कितने ऑर्डर आए?`. Compare `summary.orders` with the owner-scoped `seller_orders_summary('today')` for that session.
2. Start shop creation as a fresh seller and answer `dukan ka naam Rajasthan Textile`. Check `slots.name == "Rajasthan Textile"`. Complete city and craft, confirm once, and inspect the saved city, category and pending approval. Retry the token and check for a refusal audit.
3. Call authenticated `voice-speak` with `{"text":"आज के ऑर्डर","languageCode":"hi"}`. Check nonempty base64 `audio` and `mimeType: audio/mpeg`. Verify actual playback with the [phone script](SAATHI_DEVICE_SCRIPT.md#two-minute-speaker-and-dictation-check).
4. Stage a seeded listing price edit and check its target. Confirm once and verify the new price, unchanged stock and approval, and one success in `saathi_audit_log`. Use a second seller to verify that the first account's listing edit, order figures and audit rows are unavailable.

To roll back the functions, check out the last verified hosted source SHA separately and use the same two deploy commands. For the database, prepare a forward migration containing the previous `execute_voice_action` definition from `20261130000200_seller_voice_nav_and_draft_delete.sql`. Run the SQL suites and dry run before applying it. Restore data from private backups only with the owner's approval. [Supabase CLI](https://supabase.com/docs/reference/cli/supabase-db-dump)

## Follow-up rollout · 2026-11-30

The five version 6 functions matched all 14 downloaded TypeScript sources at `b6dd60c933321b0b0bafb5ceb94e6d5447a95089` and `be54e549e630887ba418ed0353bd67bf3421a2ae`. The five functions were redeployed from `5c9f1050977e0927ee9592df481e1cacae0258b6` and verified active at version 7 at 05:05:48 IST. A fresh download matched all 15 deployed TypeScript sources. Use `b6dd60c933321b0b0bafb5ceb94e6d5447a95089` for a function rollback of this follow-up.

Live smoke verified one audit row each for a restricted payment request and an invalid confirmation request. After owner approval and fresh private schema and data backups, `20261130000400_draft_photo_cleanup` was applied. The final dry run reported the remote database was up to date. An authenticated synthetic seller uploaded a private draft photo, deleted the draft, and removed the queued object through the Storage API. A separate buyer saw no queued paths. Completion returned HTTP 204 with zero queued paths, and both a fresh download and a new signed-URL request returned HTTP 400. This verifies origin availability after cleanup. Previously cached downloads were outside the successful probe. [Hosted evaluation](SAATHI_EVAL.md)

## Original integrated rollout

**Integrated rollout applied on 2026-11-30.** The owner approved the three migrations below. Supabase CLI 3.4.0 confirmed 27 applied migrations and all five Edge Functions active at version 6. The deployed source is `b6dd60c933321b0b0bafb5ceb94e6d5447a95089`. The app’s ignored `.env.dev.json` points to `karigar-dev` (`qbascxzkjnnkxfmksliz`).

The integrated dry run returned these three files. All three are now applied.

| Version | Migration |
| --- | --- |
| `20261130000100` | `ai_usage_input_path` |
| `20261130000200` | `seller_voice_nav_and_draft_delete` |
| `20261130000300` | `saathi_write_audit` |

From a clean audit commit on Windows, confirm the dry run with Python 3 and Supabase CLI 3.4+ installed:

```powershell
.\scripts\hosted_apply_phase7.ps1 --project-ref qbascxzkjnnkxfmksliz
```

The preceding version 5 deployment matched all 14 downloaded TypeScript sources in `e4635143049081fa5357172fea1c8df3079d9952`. Schema and data backups were 90,280 and 15,668 bytes. Both are in the private temporary backup directory recorded by the rollout CLI.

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
- Ask **आज कितने ऑर्डर आए?** in the typed Studio input. Compare `summary.orders` to `seller_orders_summary('today')` as that seller. Stage a price change with an existing fixture title, for example `product: <title>` and `price: 300` on separate lines. Confirm once and check the owned listing’s price, stock, product approval and audit row. Ask **स्टॉक खोलो** and check the response is allowlisted navigation. Verify a confirmed order transition using the short reference displayed on the Orders card.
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
| D0 target and access | Verified | Linked `karigar-dev` matches the app URL. |
| D1 history, secrets, backup and dry run | Complete | 24 migrations present before rollout. The CLI found all three required secret names and wrote nonempty schema and data backups. |
| D2 migrations and Edge deploy | Applied | 27 migration records, with `20261130000300` latest. Table/RPC catalog checks passed. Five functions active at version 6, updated 2026-11-30 at 04:37:50 IST. |
| D3 auth, SQL, price, telemetry and isolation | Verified for synthetic fixtures | All five requests without auth returned 401. Hindi typed order count and seller SQL both returned 1. Stock navigation returned `stock`. A ₹300 price edit preserved stock and approval and created an audit row that seller B could not read. Post-deploy synthetic microphone pipeline recorded all three vendor stages across 20 turns. [Measured results](SAATHI_EVAL.md) |
| D3 demo reset and reseed | Verified | Owner approved the `@demo.karigar.example.com` scope. Reset produced zero users, shops, products and orders. Reseed produced five users, two shops, four products and one order. Sign-in passwords were generated in memory. Set a phone-test password in the owner environment before signing in as a demo account. |
| D4 rollback | Source verified | Version 5 matches Git `e4635143049081fa5357172fea1c8df3079d9952`. Use this SHA for an integrated-rollout function rollback. |
| D5 device and handoff | Phone pending | [Handoff](HANDOFF.md) and [Android run sheet](DEVICE_RUN_SHEET.md). |
