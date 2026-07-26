#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

usage() {
  echo "사용법: bash scripts/run_smoke.sh [singlecycle|multicycle|both]"
  exit 1
}

MODE="${1:-both}"

run_core() {
  local core="$1"
  echo "[SMOKE] numerical workloads only :: $core"
  bash scripts/run_test.sh "$core" workloads trapezoid
  bash scripts/run_test.sh "$core" workloads bisection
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
