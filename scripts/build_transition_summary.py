#!/usr/bin/env python3
from __future__ import annotations

import csv
import sys
from collections import Counter
from pathlib import Path


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: build_transition_summary.py <state_trace.csv> <transition_counts.csv> <state_occupancy.csv>")
        return 1

    trace_path = Path(sys.argv[1])
    transition_path = Path(sys.argv[2])
    occupancy_path = Path(sys.argv[3])

    rows = []
    with trace_path.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            row["Cycle"] = int(row["Cycle"])
            row["StateCode"] = int(row["StateCode"])
            row["InstrDone"] = int(row["InstrDone"])
            row["CommitValid"] = int(row["CommitValid"])
            row["CommitRd"] = int(row["CommitRd"])
            rows.append(row)

    transitions = Counter()
    occupancy = Counter()

    prev = None
    for row in rows:
        state = row["StateName"]
        occupancy[state] += 1
        if prev is not None:
            transitions[(prev["StateName"], state)] += 1
        prev = row

    total_transitions = sum(transitions.values())
    with transition_path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["from_state", "to_state", "count", "probability"])
        for (src, dst), count in sorted(transitions.items()):
            prob = (count / total_transitions) if total_transitions else 0.0
            writer.writerow([src, dst, count, f"{prob:.6f}"])

    total_cycles = sum(occupancy.values())
    with occupancy_path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["state", "cycles", "share"])
        for state, count in sorted(occupancy.items()):
            share = (count / total_cycles) if total_cycles else 0.0
            writer.writerow([state, count, f"{share:.6f}"])

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
