#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/local_env.sh"
BUILD_ROOT="${BUILD_ROOT:-$WIN_STAGE_ROOT/build}"
SUITE="${1:-}"
TEST_NAME="${2:-}"

usage() {
  echo "usage: ./scripts/run_system_test.sh <workloads|isa> <testname>"
  exit 1
}

[[ -n "$SUITE" && -n "$TEST_NAME" ]] || usage
[[ "$SUITE" == "workloads" || "$SUITE" == "isa" ]] || usage

MANIFEST="$ROOT/tests/${SUITE}.csv"
[[ -f "$MANIFEST" ]] || { echo "manifest missing: $MANIFEST"; exit 1; }

ROW=$(awk -F, -v name="$TEST_NAME" 'NR==1{next} $1==name {print $0}' "$MANIFEST")
[[ -n "$ROW" ]] || { echo "test not found in manifest: $TEST_NAME"; exit 1; }

IFS=',' read -r name source lang result_words timeout_cycles notes <<< "$ROW"

OUTDIR="$BUILD_ROOT/multicycle_system/$SUITE/$TEST_NAME"
mkdir -p "$OUTDIR"

ELF="$OUTDIR/program.elf"
BIN="$OUTDIR/program.bin"
MEM="$OUTDIR/program.mem"
DUMP="$OUTDIR/program.dump"
SPIKE_LOG="$OUTDIR/spike_trace.log"
RTL_CSV="$OUTDIR/hw_results.csv"
CMP_CSV="$OUTDIR/compare_result.csv"
PREFIX="multicycle_system_${SUITE}_${TEST_NAME}"

COMMON_INC="-I$ROOT/src/system_common -I$ROOT/src/common"
GCC="${GCC:-riscv64-unknown-elf-gcc}"
OBJCOPY="${OBJCOPY:-riscv64-unknown-elf-objcopy}"
OBJDUMP="${OBJDUMP:-riscv64-unknown-elf-objdump}"
NM="${NM:-riscv64-unknown-elf-nm}"
SPIKE="${SPIKE:-spike}"

COMMON_FLAGS="-march=rv32i -mabi=ilp32 -O0 -nostdlib -nostartfiles -ffreestanding -fno-builtin $COMMON_INC -DRESULT_WORDS=$result_words -DDONE_IDX=$(($result_words - 1)) -DRESULT_BASE_ADDR=0x10000000"
LINKER="$ROOT/src/system_common/link_system.ld"
CRT0="$ROOT/src/common/crt0.S"

if [[ "$SUITE" == "workloads" ]]; then
  SRC="$ROOT/src/workloads/$source"
else
  SRC="$ROOT/src/isa/rv32i/$source"
fi
[[ -f "$SRC" ]] || { echo "test source missing: $SRC"; exit 1; }

echo "=== BUILD ==="
"$GCC" $COMMON_FLAGS -T "$LINKER" "$CRT0" "$SRC" -o "$ELF" -lgcc
START_ADDR=$("$NM" "$ELF" | awk '/ T _start$/ {print $1}')
echo "  _start @ 0x${START_ADDR:-UNKNOWN}"
"$OBJDUMP" -d "$ELF" > "$DUMP"
"$OBJCOPY" -O binary "$ELF" "$BIN"
python3 "$ROOT/scripts/bin_to_readmemh.py" "$BIN" "$MEM"

echo "=== SPIKE ==="
set +e
timeout 20s "$SPIKE" --isa=rv32i -l --log-commits "$ELF" > "$SPIKE_LOG" 2>&1
RC=$?
set -e
if [[ "$RC" -ne 0 && "$RC" -ne 124 ]]; then
  echo "spike failed rc=$RC"
  exit "$RC"
fi

echo "=== RTL ==="
"$ROOT/rtl/multicycle_system/run_sim.sh" "$MEM" "$RTL_CSV" "$timeout_cycles" "$result_words"
[[ -f "$RTL_CSV" ]] || { echo "RTL results missing: $RTL_CSV"; exit 1; }

echo "=== COMPARE ==="
python3 "$ROOT/scripts/compare_results.py" \
  "$SPIKE_LOG" \
  "$RTL_CSV" \
  "$CMP_CSV" \
  --result-base 0x10000000 \
  --result-words "$result_words"

echo "=== EXPORT ALIASES ==="
for base in program.elf program.bin program.mem program.dump spike_trace.log hw_results.csv compare_result.csv instr_trace.csv rtl_commit.log state_trace.csv perf_summary.csv xvlog.log xelab.log xsim.log; do
  src="$OUTDIR/$base"
  if [[ -f "$src" ]]; then
    ext="${base##*.}"
    stem="${base%.*}"
    cp "$src" "$OUTDIR/${PREFIX}_${stem}.${ext}"
  fi
done
