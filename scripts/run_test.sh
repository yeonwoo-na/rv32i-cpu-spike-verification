#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/local_env.sh"
BUILD_ROOT="${BUILD_ROOT:-$WIN_STAGE_ROOT}"
CORE="${1:-}"
SUITE="${2:-}"
TEST_NAME="${3:-}"

core_outdir() {
  case "$1" in
    singlecycle) echo "compare_singlecycle" ;;
    multicycle)  echo "compare_multicycle" ;;
    *) echo "$1" ;;
  esac
}

usage() {
  echo "usage: ./scripts/run_test.sh <singlecycle|multicycle> <workloads|isa> <testname>"
  exit 1
}

[[ -n "$CORE" && -n "$SUITE" && -n "$TEST_NAME" ]] || usage
[[ "$CORE" == "singlecycle" || "$CORE" == "multicycle" ]] || usage
[[ "$SUITE" == "workloads" || "$SUITE" == "isa" ]] || usage

MANIFEST="$ROOT/tests/${SUITE}.csv"
[[ -f "$MANIFEST" ]] || { echo "manifest missing: $MANIFEST"; exit 1; }

ROW=$(awk -F, -v name="$TEST_NAME" 'NR==1{next} $1==name {print $0}' "$MANIFEST")
[[ -n "$ROW" ]] || { echo "test not found in manifest: $TEST_NAME"; exit 1; }

IFS=',' read -r name source lang result_words timeout_cycles notes <<< "$ROW"

CORE_DIR="$(core_outdir "$CORE")"
OUTDIR="$BUILD_ROOT/$CORE_DIR/$SUITE/$TEST_NAME"
mkdir -p "$OUTDIR"

ELF="$OUTDIR/program.elf"
BIN="$OUTDIR/program.bin"
MEM="$OUTDIR/program.mem"
DUMP="$OUTDIR/program.dump"
RTL_ELF="$OUTDIR/program_rtl.elf"
RTL_BIN="$OUTDIR/program_rtl.bin"
RTL_DUMP="$OUTDIR/program_rtl.dump"
SPIKE_LOG="$OUTDIR/spike_trace.log"
RTL_CSV="$OUTDIR/hw_results.csv"
CMP_CSV="$OUTDIR/compare_result.csv"
SPIKE_CSV="$OUTDIR/compare_result.spike.csv"
PREFIX="${CORE}_${SUITE}_${TEST_NAME}"

COMMON_INC="-I$ROOT/src/common"
GCC="${GCC:-riscv64-unknown-elf-gcc}"
OBJCOPY="${OBJCOPY:-riscv64-unknown-elf-objcopy}"
OBJDUMP="${OBJDUMP:-riscv64-unknown-elf-objdump}"
NM="${NM:-riscv64-unknown-elf-nm}"
SPIKE="${SPIKE:-spike}"
SPIKE_ARGS=(--isa=rv32i -l --log-commits)

SPIKE_RESULT_BASE_ADDR="0x80002000"
RTL_RESULT_BASE_ADDR="$SPIKE_RESULT_BASE_ADDR"
SPIKE_LINKER="$ROOT/src/common/link_ref.ld"
RTL_LINKER="$SPIKE_LINKER"
if [[ "$CORE" == "multicycle" ]]; then
  SPIKE_RESULT_BASE_ADDR="0x80002000"
  RTL_RESULT_BASE_ADDR="0x10000000"
  SPIKE_LINKER="$ROOT/src/common/link_ref.ld"
  RTL_LINKER="$ROOT/src/common/link_multicycle_orig.ld"
fi
SPIKE_FLAGS="-march=rv32i -mabi=ilp32 -O0 -nostdlib -nostartfiles -ffreestanding -fno-builtin $COMMON_INC -DRESULT_BASE_ADDR=$SPIKE_RESULT_BASE_ADDR -DRESULT_WORDS=$result_words -DDONE_IDX=$(($result_words - 1))"
RTL_FLAGS="-march=rv32i -mabi=ilp32 -O0 -nostdlib -nostartfiles -ffreestanding -fno-builtin $COMMON_INC -DRESULT_BASE_ADDR=$RTL_RESULT_BASE_ADDR -DRESULT_WORDS=$result_words -DDONE_IDX=$(($result_words - 1))"
CRT0="$ROOT/src/common/crt0.S"

if [[ "$SUITE" == "workloads" ]]; then
  SRC="$ROOT/src/workloads/$source"
else
  SRC="$ROOT/src/isa/rv32i/$source"
fi
[[ -f "$SRC" ]] || { echo "test source missing: $SRC"; exit 1; }

build() {
  echo "=== BUILD ==="
  "$GCC" $SPIKE_FLAGS -T "$SPIKE_LINKER" "$CRT0" "$SRC" -o "$ELF" -lgcc

  if [[ "$CORE" == "multicycle" ]]; then
    "$GCC" $RTL_FLAGS -T "$RTL_LINKER" "$CRT0" "$SRC" -o "$RTL_ELF" -lgcc
    "$OBJDUMP" -d "$RTL_ELF" > "$RTL_DUMP"
    "$OBJCOPY" -O binary "$RTL_ELF" "$RTL_BIN"
    python3 "$ROOT/scripts/bin_to_readmemh.py" "$RTL_BIN" "$MEM"
  else
    "$OBJCOPY" -O binary "$ELF" "$BIN"
    python3 "$ROOT/scripts/bin_to_readmemh.py" "$BIN" "$MEM"
  fi

  START_ADDR=$("$NM" "$ELF" | awk '/ T _start$/ {print $1}')
  echo "  _start @ 0x${START_ADDR:-UNKNOWN}"

  "$OBJDUMP" -d "$ELF" > "$DUMP"
  if [[ "$CORE" == "multicycle" ]]; then
    cp "$RTL_BIN" "$BIN"
  fi

  echo "BUILD done"
  echo "  ELF  : $ELF"
  echo "  MEM  : $MEM"
  echo "  DUMP : $DUMP"
}

run_spike() {
  echo "=== SPIKE ==="
  set +e
  timeout 20s "$SPIKE" "${SPIKE_ARGS[@]}" "$ELF" > "$SPIKE_LOG" 2>&1
  RC=$?
  set -e
  if [[ "$RC" -ne 0 && "$RC" -ne 124 ]]; then
    echo "spike execution failed rc=$RC"
    exit "$RC"
  fi
  echo "  spike log: $SPIKE_LOG"
}

run_rtl() {
  echo "=== RTL ==="
  SIM_SH="$ROOT/rtl/$CORE/run_sim.sh"
  [[ -x "$SIM_SH" ]] || { echo "missing executable run_sim.sh: $SIM_SH"; exit 1; }
  "$SIM_SH" "$MEM" "$RTL_CSV" "$timeout_cycles" "$result_words"
  [[ -f "$RTL_CSV" ]] || { echo "RTL result missing: $RTL_CSV"; exit 1; }
}

compare() {
  echo "=== COMPARE ==="
  python3 "$ROOT/scripts/compare_results.py" \
    "$SPIKE_LOG" \
    "$RTL_CSV" \
    "$CMP_CSV" \
    --spike-result-base "$SPIKE_RESULT_BASE_ADDR" \
    --rtl-result-base "$RTL_RESULT_BASE_ADDR" \
    --result-words "$result_words"
}

write_named_aliases() {
  echo "=== EXPORT ALIASES ==="
  local files=(
    "program.elf"
    "program.bin"
    "program.mem"
    "program.dump"
    "program_rtl.elf"
    "program_rtl.bin"
    "program_rtl.dump"
    "spike_trace.log"
    "hw_results.csv"
    "compare_result.spike.csv"
    "compare_result.csv"
    "instr_trace.csv"
    "rtl_commit.log"
    "xvlog.log"
    "xelab.log"
    "xsim.log"
  )

  for base in "${files[@]}"; do
    local src="$OUTDIR/$base"
    if [[ -f "$src" ]]; then
      local ext="${base##*.}"
      local stem="${base%.*}"
      local dst="$OUTDIR/${PREFIX}_${stem}.${ext}"
      cp "$src" "$dst"
      echo "  alias : $dst"
    fi
  done
}

build
run_spike
run_rtl
compare
write_named_aliases
