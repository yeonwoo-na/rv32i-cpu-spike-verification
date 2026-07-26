# RV32I CPU Design & Spike Verification

RV32I single-cycle/multi-cycle CPU를 SystemVerilog로 구현하고, 동일한 C/ASM workload를 Spike와 RTL simulation에서 실행해 자동 비교하는 검증 프로젝트입니다.

<p align="center">
  <img src="assets/readme/hero.png" alt="RV32I ISA 테스트별 single-cycle과 multi-cycle 완료 cycle 비교" width="900">
</p>

## 핵심 성과

- RV32I ISA test `10/10` PASS
- 수치해석 workload `2/2` PASS (`trapezoid`, `bisection`)
- Spike를 golden reference로 사용해 RTL 결과를 CSV 단위로 자동 비교
- single-cycle과 multi-cycle의 cycle, timing, utilization, power 비교
- multi-cycle 상태 점유율과 상태 전이 raw data 수집

## 검증 흐름

```text
C / Assembly test
  -> RISC-V GCC build
  -> ELF / program.mem 생성
  -> Spike reference 실행
  -> Vivado XSim RTL 실행
  -> 결과 CSV 정규화
  -> register / memory / signature 자동 비교
```

## 저장소 구조

```text
rv32i-cpu-spike-verification/
├─ assets/readme/                  README 대표 이미지
├─ src/                            C/ASM ISA tests 및 workloads
├─ rtl/
│  ├─ singlecycle/                 single-cycle CPU
│  ├─ multicycle/                  multi-cycle CPU
│  ├─ multicycle_spike/            Spike 비교용 wrapper
│  ├─ multicycle_system/           APB/UART 포함 system 구성
│  └─ common/                      공통 testbench
├─ tests/                          regression manifest
├─ scripts/                        build, simulation, 비교 자동화
├─ analysis/single-vs-multicycle/  분석 CSV, notebook, 그래프
├─ results/synthesis/              timing, utilization, power report
├─ docs/                           실행 및 결과 해석 문서
├─ config/                         로컬 툴 경로 설정
└─ README.md
```

## 빠른 시작

WSL에 RISC-V GCC와 Spike가 설치되어 있고, Windows에 Vivado/XSim이 설치된 환경을 기준으로 합니다.

```bash
bash scripts/bootstrap.sh
bash scripts/check_env.sh
bash scripts/run_smoke.sh both
bash scripts/run_all_isa.sh both
```

환경별 Vivado와 출력 경로는 `config/local_env.sh`에서 조정합니다. 자세한 내용은 [Quick Start](docs/quickstart.md)를 참고하세요.

## 결과 읽기

- `analysis/single-vs-multicycle/`: 구조별 성능 비교 CSV와 그래프
- `results/synthesis/`: 합성 후 timing, utilization, power report
- [Outputs & Analysis](docs/results-and-analysis.md): 주요 결과 파일과 해석 기준

## 기술

`SystemVerilog` `Verilog` `C` `RISC-V GCC` `Spike` `Vivado/XSim` `Python` `Bash` `Jupyter` `WSL`
