#!/usr/bin/env python3
import argparse
import csv
import subprocess
from pathlib import Path


def load_suite_tests(root: Path, suites, selected_tests):
    requested = []
    selected = set(selected_tests)
    for suite in suites:
        if suite == "isa":
            manifest = root / "tests" / "regression_singlecycle_isa.csv"
            with manifest.open("r", encoding="utf-8") as f:
                for row in csv.DictReader(f):
                    enabled = row.get("enabled", "1").strip().lower()
                    if enabled not in ("1", "true", "yes"):
                        continue
                    if selected and row["name"] not in selected:
                        continue
                    requested.append((suite, row["name"]))
        elif suite == "workloads":
            manifest = root / "tests" / "workloads.csv"
            with manifest.open("r", encoding="utf-8") as f:
                for row in csv.DictReader(f):
                    if selected and row["name"] not in selected:
                        continue
                    requested.append((suite, row["name"]))
        else:
            raise ValueError(f"unsupported suite: {suite}")
    return requested


def core_output_dir(core: str) -> str:
    if core == "singlecycle":
        return "compare_singlecycle"
    if core == "multicycle":
        return "compare_multicycle"
    return core


def needs_run(build_root: Path, core: str, suite: str, test_name: str) -> bool:
    build_dir = build_root / core_output_dir(core) / suite / test_name
    required = [
        build_dir / "compare_result.csv",
        build_dir / "hw_results.csv",
        build_dir / "instr_trace.csv",
        build_dir / "spike_trace.log",
        build_dir / "xsim.log",
    ]
    return not all(path.exists() for path in required)


def main():
    ap = argparse.ArgumentParser(description="Run single-cycle and multicycle comparison regressions")
    ap.add_argument("--root", default="/home/id/rv32i_result_verify")
    ap.add_argument("--build-root", default="/mnt/c/rv32i_verify_runs")
    ap.add_argument("--output-dir", default=None)
    ap.add_argument("--cores", nargs="+", default=["singlecycle", "multicycle"])
    ap.add_argument("--suites", nargs="+", default=["isa", "workloads"])
    ap.add_argument("--tests", nargs="*", default=[])
    ap.add_argument("--skip-run", action="store_true")
    ap.add_argument("--only-missing", action="store_true")
    ap.add_argument("--analyze", action="store_true")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    build_root = Path(args.build_root).resolve()
    requested = load_suite_tests(root, args.suites, args.tests)

    if not args.skip_run:
        run_test = root / "scripts" / "run_test.sh"
        for core in args.cores:
            for suite, test_name in requested:
                if args.only_missing and not needs_run(build_root, core, suite, test_name):
                    print(f"skip existing: {core} {suite} {test_name}")
                    continue
                print(f"run: {core} {suite} {test_name}")
                rc = subprocess.call([str(run_test), core, suite, test_name])
                if rc != 0:
                    raise SystemExit(f"run failed: {core} {suite} {test_name} rc={rc}")

    if not args.analyze:
        return

    if not args.output_dir:
        raise SystemExit("--analyze requires --output-dir")

    output_dir = Path(args.output_dir).resolve()
    analyze = root / "scripts" / "analyze_perf_markov.py"
    cmd = [
        "python3",
        str(analyze),
        "--root",
        str(root),
        "--build-root",
        str(build_root),
        "--output-dir",
        str(output_dir),
        "--cores",
        *args.cores,
        "--suites",
        *args.suites,
    ]
    if args.tests:
        cmd.extend(["--tests", *args.tests])
    raise SystemExit(subprocess.call(cmd))


if __name__ == "__main__":
    main()
