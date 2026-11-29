#!/usr/bin/env bash
set -euo pipefail
exec python3 "$(dirname "$0")/hosted_apply_phase7.py" "$@"
