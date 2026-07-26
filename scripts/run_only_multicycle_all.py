#!/usr/bin/env python3
from __future__ import annotations

import csv
import subprocess
from pathlib import Path


def read_names(path: Path):
    with path.open("r", encoding="utf-8") as f:
        return [row["name"] for row in csv.DictReader(f)]


def main():
    root = Path("/home/id/rv32i_result_verify")
    runner = root / "scripts" / "run_only_multicycle_test.sh"

    for test in read_names(root / "tests" / "isa.csv"):
        print(f"==== ISA:{test} ====")
        subprocess.run([str(runner), "isa", test], check=True)

    for test in read_names(root / "tests" / "workloads.csv"):
        print(f"==== WORKLOAD:{test} ====")
        subprocess.run([str(runner), "workloads", test], check=True)


if __name__ == "__main__":
    main()
