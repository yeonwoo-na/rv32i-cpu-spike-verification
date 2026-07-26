#!/usr/bin/env python3
import argparse
import csv
import re
from pathlib import Path

MEM_RE = re.compile(r"mem\s+0x([0-9a-fA-F]+)\s+0x([0-9a-fA-F]+)")


def parse_args():
    ap = argparse.ArgumentParser(description="Extract result buffer writes from spike log")
    ap.add_argument("spike_log")
    ap.add_argument("output_csv")
    ap.add_argument("--result-base", type=lambda s: int(s, 0), default=0x80002000)
    ap.add_argument("--result-words", type=int, default=16)
    return ap.parse_args()


def main() -> int:
    args = parse_args()
    result = {args.result_base + i * 4: 0 for i in range(args.result_words)}

    with Path(args.spike_log).open("r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            m = MEM_RE.search(line)
            if not m:
                continue
            addr = int(m.group(1), 16)
            value = int(m.group(2), 16)
            if addr in result:
                result[addr] = value

    with Path(args.output_csv).open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["address", "value"])
        for addr in sorted(result.keys()):
            w.writerow([f"0x{addr:08x}", f"0x{result[addr] & 0xffffffff:08x}"])

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
