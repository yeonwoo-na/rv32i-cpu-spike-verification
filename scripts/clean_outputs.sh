#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/local_env.sh"

rm -rf "$WIN_STAGE_ROOT"
mkdir -p "$WIN_STAGE_ROOT" "$BUILD_ROOT"
rm -rf "$ROOT/build"
echo "clean done"
