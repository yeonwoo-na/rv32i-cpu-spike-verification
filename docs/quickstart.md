# Quick Start

## 요구 환경

- WSL2 또는 Linux
- `riscv64-unknown-elf-gcc`
- Spike ISA simulator
- Python 3
- Windows Vivado/XSim

## 초기 설정

프로젝트 루트에서 다음 명령을 실행합니다.

```bash
bash scripts/bootstrap.sh
bash scripts/check_env.sh
```

`bootstrap.sh`는 표준 설치 경로에서 Vivado를 찾고 `config/local_env.sh`를 생성합니다. 자동 탐색에 실패하면 아래 값을 로컬 환경에 맞게 수정합니다.

```bash
VIVADO_WIN_BIN=/mnt/c/Xilinx/Vivado/<version>/bin
WIN_STAGE_ROOT=/mnt/c/rv32i_verify_runs
BUILD_ROOT=/mnt/c/rv32i_verify_runs
```

## Smoke test

두 CPU 구조에서 `trapezoid`, `bisection` workload를 실행합니다.

```bash
bash scripts/run_smoke.sh both
```

하나의 구조만 실행할 때는 `singlecycle` 또는 `multicycle`을 지정합니다.

## ISA regression

```bash
bash scripts/run_all_isa.sh both
```

실행 대상은 `tests/regression_isa.csv`의 manifest로 관리됩니다.

## 단일 테스트

```bash
bash scripts/run_test.sh singlecycle isa 00_lui_auipc
bash scripts/run_test.sh multicycle workloads trapezoid
```

각 실행은 test program build, Spike reference, XSim RTL simulation, 결과 비교 순서로 진행됩니다.
