#!/usr/bin/env python3
"""Review and optionally apply the verified Supabase Phase 7 release."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent.parent
DEV_REF = "qbascxzkjnnkxfmksliz"
FUNCTIONS = [
    "voice-interpret", "actions-execute", "voice-transcribe", "voice-speak",
    "voice-capabilities",
]
SECRETS = {"ACTION_HMAC_SECRET", "SARVAM_API_KEY", "GROQ_API_KEY"}
PHASE7_MIGRATIONS = {
    "20261129000100": "saathi_read_usage_audit",
    "20261129000200": "voice_price_actions",
    "20261129000300": "voice_daily_quota",
    "20261129000400": "saathi_khata_paid_at",
    "20261130000100": "ai_usage_input_path",
    "20261130000200": "seller_voice_nav_and_draft_delete",
    "20261130000300": "saathi_write_audit",
    "20261130000400": "draft_photo_cleanup",
}

VERIFY_SQL = """
select
  (select count(*) = 4 and bool_and(relrowsecurity)
   from pg_class where relnamespace = 'public'::regnamespace and relname in
   ('saathi_audit_log','ai_usage_events','voice_daily_quota','draft_photo_cleanup')) as tables_ok,
  (select count(*) = 10 and bool_and(prosecdef and
     exists(select 1 from unnest(proconfig) entry where entry like 'search_path=%')
     and not has_function_privilege('anon', oid, 'EXECUTE'))
   from pg_proc where pronamespace = 'public'::regnamespace and proname in
   ('seller_orders_summary','seller_sales_summary','seller_money_summary','seller_low_stock',
    'seller_top_products','ai_task_summary','cancel_pending_voice_action','execute_voice_action',
    'seller_delete_draft_product','seller_finish_draft_photo_cleanup')) as rpc_ok,
  (select count(*) = 2 and bool_and(not prosecdef and
     not has_function_privilege('anon', oid, 'EXECUTE') and
     has_function_privilege('authenticated', oid, 'EXECUTE'))
   from pg_proc where pronamespace = 'public'::regnamespace and
     proname in ('seller_voice_order_reference','seller_draft_photo_paths')) as order_ref_ok
"""


def run(*args, capture=False):
    return subprocess.run(
        args, cwd=ROOT, check=True, text=True, stdout=subprocess.PIPE if capture else None
    ).stdout


def cli(*args, capture=False):
    npm_windows_cli = ROOT / "node_modules/@supabase/cli-windows-x64/bin/supabase.exe"
    command = str(npm_windows_cli) if npm_windows_cli.is_file() else shutil.which("supabase")
    if command is None:
        raise FileNotFoundError("Supabase CLI")
    return run(command, "--agent=no", *args, capture=capture)


def db_rows(ref, sql):
    output = cli("db", "query", f"--remote={ref}", "--read-only", "--output", "json", sql, capture=True)
    result = json.loads(output)
    rows = result.get("rows", result.get("data")) if isinstance(result, dict) else result
    if not isinstance(rows, list):
        raise ValueError("Could not read the hosted query result. Check the CLI version.")
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project-ref", required=True, help="Owner-confirmed karigar-dev ref")
    parser.add_argument("--apply", action="store_true", help="Back up, apply, verify and deploy")
    parser.add_argument("--previous-commit", help="Full SHA of the previously deployed functions")
    args = parser.parse_args()

    if args.project_ref != DEV_REF:
        parser.error("The supplied ref does not match the karigar-dev release target.")
    config = json.loads((ROOT / ".env.dev.json").read_text(encoding="utf-8"))
    url = urlsplit(config["SUPABASE_URL"])
    if url.scheme != "https" or url.hostname != f"{DEV_REF}.supabase.co":
        parser.error("The app config does not point to the expected karigar-dev project.")
    if args.apply:
        if not re.fullmatch(r"[0-9a-f]{40}", args.previous_commit or ""):
            parser.error("--apply requires the verified previous deployment SHA.")
        run("git", "cat-file", "-e", f"{args.previous_commit}^{{commit}}")
        if run("git", "status", "--porcelain", "--", "supabase", capture=True).strip():
            parser.error("The deployed Supabase files must match the verified commit.")

    migrations = {}
    for file in sorted((ROOT / "supabase/migrations").glob("*.sql")):
        version, _, name = file.stem.partition("_")
        if not re.fullmatch(r"\d{14}", version) or not name or version in migrations:
            parser.error(f"Invalid or duplicate migration version in {file.name}.")
        migrations[version] = name

    # Link updates local CLI metadata only. Every subsequent hosted target is explicit.
    cli("link", "--project-ref", DEV_REF)
    cli("migration", "list", f"--remote={DEV_REF}")
    remote = db_rows(DEV_REF, "select version, name from supabase_migrations.schema_migrations order by version")
    remote_versions = set()
    for entry in remote:
        version = entry["version"]
        if migrations.get(version) is None or entry["name"] != migrations[version]:
            parser.error(f"Migration version/name drift at {version}. Stop and reconcile with the owner.")
        remote_versions.add(version)
    if not remote_versions.issuperset(v for v in migrations if v <= "20261128002000"):
        parser.error("One or more expected pre-Phase 7 migrations are missing from hosted history.")
    pending = sorted(set(migrations) - remote_versions)
    if any(PHASE7_MIGRATIONS.get(v) != migrations[v] for v in pending):
        parser.error("Pending migrations include files outside the reviewed Phase 7 list.")
    if remote_versions and any(v < max(remote_versions) for v in pending):
        parser.error("Hosted history has a gap before an applied migration.")
    print("Pending migration filenames", flush=True)
    for version in pending:
        print(f"  {version}_{migrations[version]}.sql", flush=True)

    output = cli("secrets", "list", f"--remote={DEV_REF}", capture=True)
    names = set(re.findall(r"^\s*[|│]?\s*([A-Z][A-Z0-9_]+)\s*[|│]", output, re.MULTILINE))
    print("Required configured secret names:", ", ".join(sorted(SECRETS & names)) or "none", flush=True)
    missing = SECRETS - names
    if missing:
        print("Missing secret names:", ", ".join(sorted(missing)), flush=True)

    cli("db", "push", f"--remote={DEV_REF}", "--dry-run", "--skip-vault")
    if not args.apply:
        return
    if missing:
        parser.error("Set the missing secret names before applying.")
    if input(f"Type {DEV_REF} to approve the migration list and deploy: ").strip() != DEV_REF:
        parser.error("Apply cancelled.")

    print(f"Previous deployed commit: {args.previous_commit}", flush=True)
    print(f"Candidate commit: {run('git', 'rev-parse', 'HEAD', capture=True).strip()}", flush=True)
    backup = Path(tempfile.mkdtemp(prefix="karigar-phase7-backup-"))
    print(f"Private backup directory: {backup}", flush=True)
    cli("db", "dump", f"--remote={DEV_REF}", "-f", str(backup / "backup_schema.sql"))
    cli("db", "dump", f"--remote={DEV_REF}", "--data-only", "-f", str(backup / "backup_data.sql"))
    if any((backup / name).stat().st_size == 0 for name in ("backup_schema.sql", "backup_data.sql")):
        parser.error("A database backup is empty.")
    cli("db", "push", f"--remote={DEV_REF}", "--skip-vault")
    verified = db_rows(DEV_REF, VERIFY_SQL)
    if len(verified) != 1 or not all(verified[0].get(key) is True for key in ("tables_ok", "rpc_ok", "order_ref_ok")):
        parser.error("Hosted catalog checks failed. Stop before deploying functions.")
    cli("functions", "deploy", *FUNCTIONS, f"--remote={DEV_REF}", "--use-api")
    print("Functions deployed. Complete the live checks in docs/HOSTED_APPLY_PHASE7.md.")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        print(f"Supabase or Git command failed with exit code {error.returncode}.", file=sys.stderr)
        sys.exit(1)
    except (OSError, ValueError, KeyError, EOFError) as error:
        print(f"Preflight stopped ({type(error).__name__}). Verify configuration and CLI output.", file=sys.stderr)
        sys.exit(1)
