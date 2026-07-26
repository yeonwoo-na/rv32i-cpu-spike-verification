#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/local_env.sh"

echo "== project =="
echo "$ROOT"
echo

echo "== compiler / spike =="
which riscv64-unknown-elf-gcc
which spike
python3 --version
echo

echo "== vivado =="
if [ -z "${VIVADO_WIN_BIN:-}" ] || [ ! -d "${VIVADO_WIN_BIN:-/nope}" ]; then
  echo "Vivado not found automatically under C/D drive."
  echo "Expected standard install path under C: or D:."
  exit 1
fi

echo "$VIVADO_WIN_BIN"
ls "$VIVADO_WIN_BIN"/xvlog* "$VIVADO_WIN_BIN"/xelab* "$VIVADO_WIN_BIN"/xsim*
echo

echo "== output root =="
echo "$WIN_STAGE_ROOT"
echo "$BUILD_ROOT"
mkdir -p "$WIN_STAGE_ROOT" "$BUILD_ROOT"
echo

echo "== project build dir =="
if [ -e "$ROOT/build" ]; then
  ls -ld "$ROOT/build"
else
  echo "(not present, expected)"
fi
