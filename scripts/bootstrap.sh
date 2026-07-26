#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG_DIR="$ROOT/config"
CONFIG="$CONFIG_DIR/local_env.sh"

find_vivado_bin() {
  for p in \
    /mnt/c/Xilinx/Vivado/*/bin \
    /mnt/c/Vivado/*/bin \
    /mnt/c/AMD/Vivado/*/bin \
    /mnt/d/Xilinx/Vivado/*/bin \
    /mnt/d/Vivado/*/bin \
    /mnt/d/AMD/Vivado/*/bin
  do
    [ -d "$p" ] || continue
    ls "$p"/xvlog* "$p"/xelab* "$p"/xsim* >/dev/null 2>&1 && { echo "$p"; return 0; }
  done
  return 1
}

mkdir -p "$CONFIG_DIR"
VIVADO_AUTO="$(find_vivado_bin || true)"

cat > "$CONFIG" <<CFG
#!/usr/bin/env bash
VIVADO_WIN_BIN=${VIVADO_AUTO}
WIN_STAGE_ROOT=/mnt/c/rv32i_verify_runs
BUILD_ROOT=/mnt/c/rv32i_verify_runs
CMD_EXE=/mnt/c/Windows/System32/cmd.exe
export VIVADO_WIN_BIN WIN_STAGE_ROOT BUILD_ROOT CMD_EXE
CFG

# shellcheck disable=SC1090
source "$CONFIG"

mkdir -p "$WIN_STAGE_ROOT" "$BUILD_ROOT"

if [ -e "$ROOT/build" ]; then
  rm -rf "$ROOT/build"
fi

chmod +x "$ROOT"/scripts/*.sh 2>/dev/null || true
chmod +x "$ROOT"/scripts/*.py 2>/dev/null || true
chmod +x "$ROOT"/rtl/singlecycle/run_sim.sh 2>/dev/null || true
chmod +x "$ROOT"/rtl/multicycle/run_sim.sh 2>/dev/null || true
chmod +x "$ROOT"/rtl/multicycle_spike/run_sim.sh 2>/dev/null || true
chmod +x "$ROOT"/rtl/multicycle_system/run_sim.sh 2>/dev/null || true

find "$ROOT" -type f \( -name '*:Zone*' -o -name '*Zone.Identifier*' -o -name '*.Identifier' \) -delete || true
find "$ROOT" -type d -name '__pycache__' -prune -exec rm -rf {} + 2>/dev/null || true

echo "bootstrap done"
echo "project    : $ROOT"
echo "vivado     : ${VIVADO_WIN_BIN:-NOT FOUND}"
echo "output root: $WIN_STAGE_ROOT"
echo "result root: $BUILD_ROOT"
echo
echo "single-cycle editable RTL source dir : $ROOT/rtl/singlecycle/src"
echo "multi-cycle editable RTL source dir  : $ROOT/rtl/multicycle/src"
echo
echo "next:"
echo " bash scripts/check_env.sh"
echo " bash scripts/run_smoke.sh"
echo " bash scripts/run_all_isa.sh"
