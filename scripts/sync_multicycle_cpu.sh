#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC_WIN_DEFAULT="/mnt/c/Users/nayun/verilog20.2/Ondevice_verilog/In_progress/RISC-V_Multi_Cycle/RISC-V_Multi_Cycle.srcs/sources_1/cpu"
SRC_WIN="${1:-$SRC_WIN_DEFAULT}"
DST="$ROOT/rtl/multicycle/src"

[[ -d "$SRC_WIN" ]] || { echo "source cpu dir missing: $SRC_WIN" >&2; exit 1; }

mkdir -p "$DST"
rm -f "$DST"/*
cp -av "$SRC_WIN"/. "$DST"/

echo "sync done"
echo "  source : $SRC_WIN"
echo "  target : $DST"
