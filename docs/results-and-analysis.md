# Outputs & Analysis

## 검증 결과

현재 보존된 요약 결과는 다음과 같습니다.

| Architecture | ISA | Workload | ISA 평균 완료 cycle |
|---|---:|---:|---:|
| Single-cycle | 10/10 PASS | 2/2 PASS | 170.3 |
| Multi-cycle | 10/10 PASS | 2/2 PASS | 1067.3 |

multi-cycle은 한 instruction을 여러 상태로 나누어 처리하므로 완료 cycle은 증가하지만, 한 cycle의 critical path를 줄일 수 있습니다. 실제 비교는 cycle 수만이 아니라 합성 후 timing, utilization, power를 함께 봐야 합니다.

## 주요 결과 위치

```text
analysis/single-vs-multicycle/
├─ single_vs_multi_overview.csv
├─ single_vs_multi_test_compare.csv
├─ single_vs_multi_suite_summary.csv
├─ single_vs_multi_pcp_long.csv
├─ single_vs_multi_visualization.ipynb
└─ plot_section*.png

results/synthesis/
├─ *_timing_summary_routed.rpt
├─ *_utilization_routed.rpt
└─ *_power_routed.rpt
```

## 실행별 비교 산출물

자동화 script는 실행 directory에 다음 파일을 생성합니다.

- `compare_result.csv`: Spike와 RTL의 최종 비교 결과
- `hw_results.csv`: RTL에서 수집한 signature/result
- `instr_trace.csv`: instruction trace
- `spike_trace.log`: Spike reference trace
- `xsim.log`: Vivado XSim log

## 분석 재실행

기존 결과만 다시 분석할 때는 `scripts/run_perf_compare.py`의 `--skip-run`, `--analyze`, `--output-dir` 옵션을 사용할 수 있습니다.

```bash
python3 scripts/run_perf_compare.py \
  --root "$PWD" \
  --build-root /mnt/c/rv32i_verify_runs \
  --skip-run \
  --analyze \
  --output-dir analysis/single-vs-multicycle
```

그래프와 표의 원본 데이터는 CSV로 함께 보존해 결과를 다시 확인할 수 있도록 했습니다.
