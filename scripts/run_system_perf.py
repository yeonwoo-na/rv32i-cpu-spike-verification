#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import subprocess
from pathlib import Path


def load_tests(root: Path, suites, selected):
    tests = []
    selected_set = set(selected)
    for suite in suites:
        manifest = root / "tests" / f"{suite}.csv"
        with manifest.open("r", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                name = row["name"]
                if selected_set and name not in selected_set:
                    continue
                tests.append((suite, name))
    return tests


def main():
    ap = argparse.ArgumentParser(description="Run multicycle system tests and analyze performance")
    ap.add_argument("--root", default="/home/id/rv32i_result_verify")
    ap.add_argument("--output-dir", default=None)
    ap.add_argument("--suites", nargs="+", default=["isa", "workloads"])
    ap.add_argument("--tests", nargs="*", default=[])
    ap.add_argument("--skip-run", action="store_true")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    output_dir = Path(args.output_dir).resolve() if args.output_dir else (root / "analysis" / "system_latest")
    requested = load_tests(root, args.suites, args.tests)

    if not args.skip_run:
        runner = root / "scripts" / "run_system_test.sh"
        for suite, test_name in requested:
            print(f"run: multicycle_system {suite} {test_name}")
            rc = subprocess.call([str(runner), suite, test_name])
            if rc != 0:
                raise SystemExit(f"run failed: {suite} {test_name} rc={rc}")

    analyze = root / "scripts" / "analyze_system_perf.py"
    cmd = ["python3", str(analyze), "--root", str(root), "--output-dir", str(output_dir), "--suites", *args.suites]
    if args.tests:
        cmd.extend(["--tests", *args.tests])
    raise SystemExit(subprocess.call(cmd))


if __name__ == "__main__":
    main()
