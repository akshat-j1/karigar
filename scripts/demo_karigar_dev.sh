#!/usr/bin/env bash
set -euo pipefail

# Repeatable demo fixture manager strictly for karigar-dev (qbascxzkjnnkxfmksliz).
# Never stores passwords or service-role keys.

DEV_PROJECT_REF="qbascxzkjnnkxfmksliz"
EXPECTED_URL="https://${DEV_PROJECT_REF}.supabase.co"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${REPO_ROOT}/.env.dev.json"
LINKED_REF_FILE="${REPO_ROOT}/supabase/.temp/project-ref"

run_supabase() {
  if command -v supabase >/dev/null 2>&1; then
    supabase "$@"
  else
    npx --yes supabase "$@"
  fi
}

usage() {
  cat <<'EOF'
Usage: ./scripts/demo_karigar_dev.sh <seed|reset|status>

Environment:
  KARIGAR_DEMO_PASSWORD   Optional password for creating @demo.karigar.example.com
                          auth users during 'seed'. If omitted, prompts securely.
EOF
}

require_dev_target() {
  if [[ ! -f "${ENV_FILE}" ]]; then
    echo "Error: ${ENV_FILE} not found. Configure karigar-dev first (see docs/SETUP.md)." >&2
    exit 1
  fi
  if [[ -f "${LINKED_REF_FILE}" ]]; then
    local linked_ref
    linked_ref="$(tr -d '[:space:]' < "${LINKED_REF_FILE}")"
    if [[ "${linked_ref}" != "${DEV_PROJECT_REF}" ]]; then
      echo "Refusing to run: linked Supabase project '${linked_ref}' != karigar-dev '${DEV_PROJECT_REF}'." >&2
      exit 1
    fi
  fi
  SUPABASE_URL="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["SUPABASE_URL"])' "${ENV_FILE}")"
  SUPABASE_ANON_KEY="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["SUPABASE_ANON_KEY"])' "${ENV_FILE}")"
  if [[ "${SUPABASE_URL}" != "${EXPECTED_URL}" ]]; then
    echo "Refusing to run: SUPABASE_URL (${SUPABASE_URL}) does not match karigar-dev (${EXPECTED_URL})." >&2
    exit 1
  fi
}

ensure_demo_user() {
  local email="$1"
  local password="$2"
  local body
  body="$(python3 -c 'import json,sys; print(json.dumps({"email": sys.argv[1], "password": sys.argv[2]}))' "${email}" "${password}")"
  local status
  status="$(curl -s -o /tmp/karigar_demo_signup.json -w '%{http_code}' \
    -X POST "${SUPABASE_URL}/auth/v1/signup" \
    -H "apikey: ${SUPABASE_ANON_KEY}" \
    -H "content-type: application/json" \
    -d "${body}")"
  if [[ "${status}" == "200" || "${status}" == "201" ]]; then
    echo "  created auth user: ${email}"
  elif [[ "${status}" == "422" ]] && grep -q 'user_already_exists' /tmp/karigar_demo_signup.json; then
    echo "  reusing auth user: ${email}"
  else
    echo "Error creating ${email} (HTTP ${status}):" >&2
    cat /tmp/karigar_demo_signup.json >&2
    rm -f /tmp/karigar_demo_signup.json
    exit 1
  fi
  rm -f /tmp/karigar_demo_signup.json
}

cmd="${1:-}"
case "${cmd}" in
  seed)
    require_dev_target
    if [[ -z "${KARIGAR_DEMO_PASSWORD:-}" ]]; then
      if [[ ! -t 0 ]]; then
        echo "Error: set KARIGAR_DEMO_PASSWORD when running non-interactively." >&2
        exit 1
      fi
      read -r -s -p "Enter temporary password for synthetic demo accounts (min 8 chars): " KARIGAR_DEMO_PASSWORD
      echo
    fi
    if [[ ${#KARIGAR_DEMO_PASSWORD} -lt 8 ]]; then
      echo "Error: demo password must be at least 8 characters." >&2
      exit 1
    fi
    echo "Preparing synthetic @demo.karigar.example.com users on karigar-dev..."
    for email in \
      demo-admin@demo.karigar.example.com \
      demo-buyer@demo.karigar.example.com \
      demo-seller-fresh@demo.karigar.example.com \
      demo-seller-pottery@demo.karigar.example.com \
      demo-seller-textiles@demo.karigar.example.com
    do
      ensure_demo_user "${email}" "${KARIGAR_DEMO_PASSWORD}"
    done
    echo "Seeding synthetic shops, products, stories, and sample order on karigar-dev..."
    run_supabase --agent=no --dns-resolver=https --yes db query --remote -f "${SCRIPT_DIR}/demo_seed.sql"
    echo "Demo fixtures ready on karigar-dev."
    ;;
  reset)
    require_dev_target
    echo "Removing only @demo.karigar.example.com demo fixtures on karigar-dev..."
    run_supabase --agent=no --dns-resolver=https --yes db query --remote -f "${SCRIPT_DIR}/demo_reset.sql"
    echo "Demo fixtures cleaned up cleanly."
    ;;
  status)
    require_dev_target
    run_supabase --agent=no --dns-resolver=https --yes db query --remote "
      select
        (select count(*) from auth.users where email like '%@demo.karigar.example.com') as demo_users,
        (select count(*) from public.seller_profiles where owner_user_id in (select id from auth.users where email like '%@demo.karigar.example.com')) as demo_shops,
        (select count(*) from public.products where shop_id in (select id from public.seller_profiles where owner_user_id in (select id from auth.users where email like '%@demo.karigar.example.com'))) as demo_products,
        (select count(*) from public.orders where buyer_user_id in (select id from auth.users where email like '%@demo.karigar.example.com') or seller_user_id in (select id from auth.users where email like '%@demo.karigar.example.com')) as demo_orders;
    "
    ;;
  *)
    usage
    exit 1
    ;;
esac
