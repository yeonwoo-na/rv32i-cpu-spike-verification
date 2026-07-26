#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="rv32i_result_verify"
OUT="${HOME}/${NAME}.tgz"

find "$ROOT" -type f \( -name '*:Zone*' -o -name '*Zone.Identifier*' -o -name '*.Identifier' \) -delete || true

bash "$ROOT/scripts/bootstrap.sh"

tar \
  --exclude='./build' \
  --exclude='./.git' \
  --exclude='./*.tgz' \
  --exclude='./*.zip' \
  --exclude='./__pycache__' \
  --exclude='./*.pyc' \
  -czf "$OUT" \
  -C "$ROOT" .

echo "created: $OUT"
echo
echo "receiver commands:"
echo "  cd ~"
echo "  mkdir -p rv32i_result_verify"
echo "  tar -xzf rv32i_result_verify.tgz -C rv32i_result_verify"
echo "  cd ~/rv32i_result_verify"
echo "  bash scripts/bootstrap.sh"
echo "  bash scripts/check_env.sh"
echo "  bash scripts/run_smoke.sh"
echo "  bash scripts/run_all_isa.sh"
