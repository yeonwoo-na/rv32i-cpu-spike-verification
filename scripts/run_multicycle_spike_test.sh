#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/local_env.sh"
BUILD_ROOT="${BUILD_ROOT:-$WIN_STAGE_ROOT}"
SUITE="${1:-}"
TEST_NAME="${2:-}"

usage() {
  echo "usage: ./scripts/run_multicycle_spike_test.sh <workloads|isa> <testname>"
  exit 1
}

[[ -n "$SUITE" && -n "$TEST_NAME" ]] || usage
[[ "$SUITE" == "workloads" || "$SUITE" == "isa" ]] || usage

MANIFEST="$ROOT/tests/${SUITE}.csv"
ROW=$(awk -F, -v name="$TEST_NAME" 'NR==1{next} $1==name {print $0}' "$MANIFEST")
[[ -n "$ROW" ]] || { echo "test not found: $TEST_NAME"; exit 1; }
IFS=',' read -r name source lang result_words timeout_cycles notes <<< "$ROW"

OUTDIR="$BUILD_ROOT/only_multicycle/$SUITE/$TEST_NAME"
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
STATE_TRACE="$OUTDIR/state_trace.csv"
TRANSITION_CSV="$OUTDIR/transition_counts.csv"
OCCUPANCY_CSV="$OUTDIR/state_occupancy.csv"

COMMON_INC="-I$ROOT/src/common"
GCC="${GCC:-riscv64-unknown-elf-gcc}"
OBJCOPY="${OBJCOPY:-riscv64-unknown-elf-objcopy}"
OBJDUMP="${OBJDUMP:-riscv64-unknown-elf-objdump}"
NM="${NM:-riscv64-unknown-elf-nm}"
SPIKE="${SPIKE:-spike}"
SPIKE_ARGS=(--isa=rv32i -l --log-commits)
SPIKE_RESULT_BASE_ADDR="0x80002000"
RTL_RESULT_BASE_ADDR="0x10000000"
SPIKE_FLAGS="-march=rv32i -mabi=ilp32 -O0 -nostdlib -nostartfiles -ffreestanding -fno-builtin $COMMON_INC -DRESULT_BASE_ADDR=$SPIKE_RESULT_BASE_ADDR -DRESULT_WORDS=$result_words -DDONE_IDX=$(($result_words - 1))"
RTL_FLAGS="-march=rv32i -mabi=ilp32 -O0 -nostdlib -nostartfiles -ffreestanding -fno-builtin $COMMON_INC -DRESULT_BASE_ADDR=$RTL_RESULT_BASE_ADDR -DRESULT_WORDS=$result_words -DDONE_IDX=$(($result_words - 1))"
SPIKE_LINKER="$ROOT/src/common/link_ref.ld"
RTL_LINKER="$ROOT/src/common/link_multicycle_orig.ld"
CRT0="$ROOT/src/common/crt0.S"

if [[ "$SUITE" == "workloads" ]]; then
  SRC="$ROOT/src/workloads/$source"
else
  SRC="$ROOT/src/isa/rv32i/$source"
fi

"$GCC" $SPIKE_FLAGS -T "$SPIKE_LINKER" "$CRT0" "$SRC" -o "$ELF" -lgcc
"$OBJDUMP" -d "$ELF" > "$DUMP"
"$GCC" $RTL_FLAGS -T "$RTL_LINKER" "$CRT0" "$SRC" -o "$RTL_ELF" -lgcc
"$OBJDUMP" -d "$RTL_ELF" > "$RTL_DUMP"
"$OBJCOPY" -O binary "$RTL_ELF" "$RTL_BIN"
cp "$RTL_BIN" "$BIN"
python3 "$ROOT/scripts/bin_to_readmemh.py" "$RTL_BIN" "$MEM"

set +e
timeout 20s "$SPIKE" "${SPIKE_ARGS[@]}" "$ELF" > "$SPIKE_LOG" 2>&1
RC=$?
set -e
if [[ "$RC" -ne 0 && "$RC" -ne 124 ]]; then
  echo "spike failed rc=$RC"
  exit "$RC"
fi

"$ROOT/rtl/multicycle_spike/run_sim.sh" "$MEM" "$RTL_CSV" "$timeout_cycles" "$result_words"
python3 "$ROOT/scripts/compare_results.py" "$SPIKE_LOG" "$RTL_CSV" "$CMP_CSV" --spike-result-base "$SPIKE_RESULT_BASE_ADDR" --rtl-result-base "$RTL_RESULT_BASE_ADDR" --result-words "$result_words"
python3 "$ROOT/scripts/build_transition_summary.py" "$STATE_TRACE" "$TRANSITION_CSV" "$OCCUPANCY_CSV"
