#!/usr/bin/env python3
from __future__ import annotations

import csv
import math
import re
import argparse
from collections import Counter
from pathlib import Path

EXEC_RE = re.compile(r"^core\s+\d+:\s+0x([0-9a-fA-F]+)\s+\(0x([0-9a-fA-F]+)\)\s+([^\s]+)")

LOADS = {"lb", "lh", "lw", "lbu", "lhu"}
STORES = {"sb", "sh", "sw"}
BRANCHES = {"beq", "bne", "blt", "bge", "bltu", "bgeu"}
JUMPS = {"jal", "jalr"}
UTYPES = {"lui", "auipc"}
ALU_IMM = {"addi", "slti", "sltiu", "xori", "ori", "andi", "slli", "srli", "srai"}
ALU_REG = {"add", "sub", "sll", "slt", "sltu", "xor", "srl", "sra", "or", "and"}
ALIASES = {"li": "addi", "mv": "addi", "nop": "addi", "jr": "jalr", "ret": "jalr", "j": "jal"}


def read_names(path: Path):
    with path.open("r", encoding="utf-8") as f:
        return [row["name"] for row in csv.DictReader(f)]


def load_single_row(path: Path):
    if not path.exists():
        return {}
    with path.open("r", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            return row
    return {}


def compare_stats(path: Path):
    total = passed = failed = 0
    if not path.exists():
        return total, passed, failed
    with path.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            total += 1
            match = int(row["match"])
            passed += match
            failed += 1 - match
    return total, passed, failed


def classify(mnemonic: str):
    m = ALIASES.get(mnemonic.lower(), mnemonic.lower())
    if m in LOADS:
        return "MEM", "load"
    if m in STORES:
        return "MEM", "store"
    if m in BRANCHES:
        return "CTRL", "branch"
    if m in JUMPS:
        return "CTRL", "jump"
    if m in UTYPES:
        return "ALU", "u_type"
    if m in ALU_IMM:
        return "ALU", "alu_imm"
    if m in ALU_REG:
        return "ALU", "alu_reg"
    return "ALU", "other"


def spike_stats(path: Path):
    mnemonic_counts = Counter()
    class_counts = Counter()
    group_counts = Counter()
    if not path.exists():
        return 0, 0, 0, 0, 0, 0, 0
    with path.open("r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            m = EXEC_RE.match(line)
            if not m:
                continue
            mnemonic = ALIASES.get(m.group(3).lower(), m.group(3).lower())
            cls, group = classify(mnemonic)
            mnemonic_counts[mnemonic] += 1
            class_counts[cls] += 1
            group_counts[group] += 1
    dynamic = sum(mnemonic_counts.values())
    total = dynamic or 1
    return (
        dynamic,
        len(mnemonic_counts),
        class_counts["ALU"] / total,
        class_counts["MEM"] / total,
        class_counts["CTRL"] / total,
        group_counts["load"] / total,
        group_counts["store"] / total,
        group_counts["branch"] / total,
        group_counts["jump"] / total,
    )


def main():
    ap = argparse.ArgumentParser(description="Aggregate only_multicycle CSV outputs")
    ap.add_argument("--root", default="/home/id/rv32i_result_verify")
    ap.add_argument("--build-root", default="/mnt/c/rv32i_verify_runs")
    ap.add_argument("--output-dir", default=None)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    build_root = Path(args.build_root).resolve()
    if not args.output_dir:
        raise SystemExit("--output-dir is required")
    out_dir = Path(args.output_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    rows = []
    for suite, manifest in [("isa", root / "tests" / "isa.csv"), ("workloads", root / "tests" / "workloads.csv")]:
        for test in read_names(manifest):
            build = build_root / "only_multicycle" / suite / test
            perf = load_single_row(build / "perf_summary.csv")
            total, passed, failed = compare_stats(build / "compare_result.csv")
            dynamic, unique_mnemonics, alu_ratio, mem_ratio, ctrl_ratio, load_ratio, store_ratio, branch_ratio, jump_ratio = spike_stats(build / "spike_trace.log")
            rows.append({
                "suite": suite,
                "test": test,
                "status": perf.get("status", "missing"),
                "compare_total": total,
                "compare_pass": passed,
                "compare_fail": failed,
                "sim_cycles": int(perf.get("sim_cycles", 0) or 0),
                "dut_cycle_count": int(perf.get("dut_cycle_count", 0) or 0),
                "dut_instr_count": int(perf.get("dut_instr_count", 0) or 0),
                "cpi": float(perf.get("cpi", 0) or 0),
                "ipc": float(perf.get("ipc", 0) or 0),
                "commit_cycles": int(perf.get("commit_cycles", 0) or 0),
                "instr_done_cycles": int(perf.get("instr_done_cycles", 0) or 0),
                "fetch_cycles": int(perf.get("fetch_cycles", 0) or 0),
                "decode_cycles": int(perf.get("decode_cycles", 0) or 0),
                "mem_addr_cycles": int(perf.get("mem_addr_cycles", 0) or 0),
                "mem_read_cycles": int(perf.get("mem_read_cycles", 0) or 0),
                "mem_wb_cycles": int(perf.get("mem_wb_cycles", 0) or 0),
                "mem_write_cycles": int(perf.get("mem_write_cycles", 0) or 0),
                "exec_r_cycles": int(perf.get("exec_r_cycles", 0) or 0),
                "wb_alu_cycles": int(perf.get("wb_alu_cycles", 0) or 0),
                "branch_cycles": int(perf.get("branch_cycles", 0) or 0),
                "exec_i_cycles": int(perf.get("exec_i_cycles", 0) or 0),
                "jal_cycles": int(perf.get("jal_cycles", 0) or 0),
                "jalr_cycles": int(perf.get("jalr_cycles", 0) or 0),
                "lui_cycles": int(perf.get("lui_cycles", 0) or 0),
                "auipc_cycles": int(perf.get("auipc_cycles", 0) or 0),
                "fault_cycles": int(perf.get("fault_cycles", 0) or 0),
                "dynamic_instrs": dynamic,
                "unique_mnemonics": unique_mnemonics,
                "alu_ratio": alu_ratio,
                "mem_ratio": mem_ratio,
                "ctrl_ratio": ctrl_ratio,
                "load_ratio": load_ratio,
                "store_ratio": store_ratio,
                "branch_ratio": branch_ratio,
                "jump_ratio": jump_ratio,
            })

    with (out_dir / "run_metrics.csv").open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    print(out_dir / "run_metrics.csv")


if __name__ == "__main__":
    main()
