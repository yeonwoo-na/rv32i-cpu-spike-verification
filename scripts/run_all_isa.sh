#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

usage() {
  echo "사용법: bash scripts/run_all_isa.sh [singlecycle|multicycle|both]"
  exit 1
}

MODE="${1:-both}"
MANIFEST="tests/regression_isa.csv"
if [[ ! -f "$MANIFEST" ]]; then
  MANIFEST="tests/regression_singlecycle_isa.csv"
fi

run_core() {
  local core="$1"
  echo "[REGRESSION] ISA only :: $core"
  python3 scripts/run_regression.py --core "$core" --manifest "$MANIFEST"
}

case "$MODE" in
  singlecycle|multicycle)
    run_core "$MODE"
    ;;
  both)
    run_core singlecycle
    run_core multicycle
    ;;
  *)
    usage
    ;;
esac
