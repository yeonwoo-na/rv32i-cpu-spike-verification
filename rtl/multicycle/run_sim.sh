#!/usr/bin/env bash
set -euo pipefail

PROGRAM_MEM="${1:?program.mem path}"
HW_RESULTS="${2:?hw_results.csv path}"
TIMEOUT_CYCLES="${3:?timeout_cycles}"
RESULT_WORDS="${4:?result_words}"

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOCAL_ENV="$ROOT/config/local_env.sh"
[[ -f "$LOCAL_ENV" ]] && source "$LOCAL_ENV"

VIVADO_WIN_BIN="${VIVADO_WIN_BIN:-/mnt/d/Vivado/2020.2/bin}"
WIN_STAGE_ROOT="${WIN_STAGE_ROOT:-/mnt/c/rv32i_verify_runs}"
CMD_EXE="${CMD_EXE:-/mnt/c/Windows/System32/cmd.exe}"

RTL_DIR="$ROOT/rtl/multicycle"
RTL_SRC_DIR="$ROOT/rtl/multicycle/src"
COMMON_DIR="$ROOT/rtl/common"
BUILD_DIR="${BUILD_ROOT:-$WIN_STAGE_ROOT/build}"
OUT_DIR="$(dirname "$HW_RESULTS")"

RTL_SV_FILES=(
    "$RTL_SRC_DIR/alu.sv"
    "$RTL_SRC_DIR/branch_cmp.sv"
    "$RTL_SRC_DIR/control.sv"
    "$RTL_SRC_DIR/data_memory.sv"
    "$RTL_SRC_DIR/datapath.sv"
    "$RTL_SRC_DIR/imm_extender.sv"
    "$RTL_SRC_DIR/pc_reg.sv"
    "$RTL_SRC_DIR/reg_n.sv"
    "$RTL_SRC_DIR/register_file.sv"
    "$RTL_SRC_DIR/rom_table.sv"
    "$RTL_SRC_DIR/Top_CPU.sv"
    "$RTL_SRC_DIR/Top_Memory.sv"
    "$RTL_SRC_DIR/Top_Memory_CNTL.sv"
)

to_win() {
    wslpath -w "$1"
}

pick_tool() {
    local name="$1"
    if [[ -f "$VIVADO_WIN_BIN/$name.bat" ]]; then
        echo "$VIVADO_WIN_BIN/$name.bat"
    elif [[ -f "$VIVADO_WIN_BIN/$name.exe" ]]; then
        echo "$VIVADO_WIN_BIN/$name.exe"
    else
        echo "ERROR: cannot find $name.bat or $name.exe under $VIVADO_WIN_BIN" >&2
        exit 1
    fi
}

XVLOG_TOOL="$(pick_tool xvlog)"
XELAB_TOOL="$(pick_tool xelab)"
XSIM_TOOL="$(pick_tool xsim)"

REQUIRED_FILES=(
    "$COMMON_DIR/tb_program.sv"
    "$COMMON_DIR/multicycle_verify_top.sv"
    "$RTL_DIR/core_wrapper.sv"
    "$PROGRAM_MEM"
)
for f in "${RTL_SV_FILES[@]}"; do
    REQUIRED_FILES+=("$f")
done

for f in "${REQUIRED_FILES[@]}"; do
    [[ -f "$f" ]] || { echo "ERROR: missing file: $f" >&2; exit 1; }
done

if [[ "$PROGRAM_MEM" == "$BUILD_DIR/"* ]]; then
    REL_DIR="$(dirname "${PROGRAM_MEM#$BUILD_DIR/}")"
else
    REL_DIR="adhoc/$(basename "$(dirname "$PROGRAM_MEM")")"
fi

STAGE_DIR="$WIN_STAGE_ROOT/$REL_DIR/_sim"
SRC_STAGE="$STAGE_DIR/src"

mkdir -p "$SRC_STAGE" "$OUT_DIR"
rm -rf "$SRC_STAGE"/*
rm -rf "$STAGE_DIR"/xsim.dir \
       "$STAGE_DIR"/*.jou \
       "$STAGE_DIR"/*.log \
       "$STAGE_DIR"/*.pb \
       "$STAGE_DIR"/*.wdb \
       "$STAGE_DIR"/program.mem \
       "$STAGE_DIR"/hw_results.csv \
       "$STAGE_DIR"/instr_trace.csv \
       "$STAGE_DIR"/rtl_commit.log \
       "$STAGE_DIR"/run_xsim.bat

copy_to_stage() {
    local src="$1"
    cp "$src" "$SRC_STAGE/$(basename "$src")"
}

copy_to_stage "$COMMON_DIR/tb_program.sv"
copy_to_stage "$COMMON_DIR/multicycle_verify_top.sv"
copy_to_stage "$RTL_DIR/core_wrapper.sv"
for f in "${RTL_SV_FILES[@]}"; do
    copy_to_stage "$f"
done
cp "$PROGRAM_MEM" "$STAGE_DIR/program.mem"

compile_files=("tb_program.sv" "multicycle_verify_top.sv" "core_wrapper.sv")
for f in "${RTL_SV_FILES[@]}"; do
    compile_files+=("$(basename "$f")")
done

BAT="$STAGE_DIR/run_xsim.bat"
{
    echo "@echo off"
    echo "setlocal"
    echo "cd /d \"$(to_win "$STAGE_DIR")\""
    echo
    echo "call \"$(to_win "$XVLOG_TOOL")\" -sv ^"
    for idx in "${!compile_files[@]}"; do
        base="${compile_files[$idx]}"
        if [[ $idx -lt $((${#compile_files[@]} - 1)) ]]; then
            echo "  \"src\\$base\" ^"
        else
            echo "  \"src\\$base\""
        fi
    done
    echo "if errorlevel 1 exit /b 1"
    echo
    echo "call \"$(to_win "$XELAB_TOOL")\" tb_program -s tb_program_sim"
    echo "if errorlevel 1 exit /b 1"
    echo
    echo "call \"$(to_win "$XSIM_TOOL")\" tb_program_sim -runall ^"
    echo "  -testplusarg \"PROGRAM_MEM=program.mem\" ^"
    echo "  -testplusarg \"HW_RESULTS=hw_results.csv\" ^"
    echo "  -testplusarg \"INSTR_TRACE=instr_trace.csv\" ^"
    echo "  -testplusarg \"RTL_COMMIT=rtl_commit.log\" ^"
    echo "  -testplusarg \"RESULT_BASE=10000000\" ^"
    echo "  -testplusarg \"TIMEOUT_CYCLES=$TIMEOUT_CYCLES\" ^"
    echo "  -testplusarg \"RESULT_WORDS=$RESULT_WORDS\""
    echo "if errorlevel 1 exit /b 1"
} > "$BAT"

echo "=== RTL staging ==="
echo "  source root : $ROOT"
echo "  rtl src dir : $RTL_SRC_DIR"
echo "  stage dir   : $STAGE_DIR"
echo "  vivado bin  : $VIVADO_WIN_BIN"

"$CMD_EXE" /C "$(to_win "$BAT")"

[[ -f "$STAGE_DIR/hw_results.csv" ]] || { echo "ERROR: hw_results.csv not produced" >&2; exit 1; }

cp "$STAGE_DIR/hw_results.csv" "$HW_RESULTS"
[[ -f "$STAGE_DIR/instr_trace.csv" ]] && cp "$STAGE_DIR/instr_trace.csv" "$OUT_DIR/instr_trace.csv"
[[ -f "$STAGE_DIR/rtl_commit.log" ]] && cp "$STAGE_DIR/rtl_commit.log" "$OUT_DIR/rtl_commit.log"
[[ -f "$STAGE_DIR/xvlog.log" ]] && cp "$STAGE_DIR/xvlog.log" "$OUT_DIR/xvlog.log"
[[ -f "$STAGE_DIR/xelab.log" ]] && cp "$STAGE_DIR/xelab.log" "$OUT_DIR/xelab.log"
[[ -f "$STAGE_DIR/xsim.log" ]] && cp "$STAGE_DIR/xsim.log" "$OUT_DIR/xsim.log"

echo "RTL done"
echo "  hw_results : $HW_RESULTS"
