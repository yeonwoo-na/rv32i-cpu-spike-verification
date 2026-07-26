#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import math
import re
from collections import Counter
from pathlib import Path

CLASS_ORDER = ["ALU", "MEM", "CTRL"]
ALIASES = {
    "li": "addi",
    "mv": "addi",
    "nop": "addi",
    "jr": "jalr",
    "ret": "jalr",
    "j": "jal",
    "beqz": "beq",
    "bnez": "bne",
}
LOADS = {"lb", "lh", "lw", "lbu", "lhu"}
STORES = {"sb", "sh", "sw"}
BRANCHES = {"beq", "bne", "blt", "bge", "bltu", "bgeu"}
JUMPS = {"jal", "jalr"}
UTYPES = {"lui", "auipc"}
ALU_IMM = {"addi", "slti", "sltiu", "xori", "ori", "andi", "slli", "srli", "srai"}
ALU_REG = {"add", "sub", "sll", "slt", "sltu", "xor", "srl", "sra", "or", "and"}
EXEC_RE = re.compile(r"^core\s+\d+:\s+0x([0-9a-fA-F]+)\s+\(0x([0-9a-fA-F]+)\)\s+([^\s]+)")


def canonical_mnemonic(name: str) -> str:
    lower = name.strip().lower()
    return ALIASES.get(lower, lower)


def classify_group(mnemonic: str) -> str:
    if mnemonic in LOADS:
        return "load"
    if mnemonic in STORES:
        return "store"
    if mnemonic in BRANCHES:
        return "branch"
    if mnemonic in JUMPS:
        return "jump"
    if mnemonic in UTYPES:
        return "u_type"
    if mnemonic in ALU_IMM:
        return "alu_imm"
    if mnemonic in ALU_REG:
        return "alu_reg"
    return "other"


def classify_class(group: str) -> str:
    if group in ("load", "store"):
        return "MEM"
    if group in ("branch", "jump"):
        return "CTRL"
    return "ALU"


def entropy(counter: Counter) -> float:
    total = sum(counter.values())
    if total <= 0:
        return 0.0
    value = 0.0
    for count in counter.values():
        if count:
            p = count / total
            value -= p * math.log2(p)
    return value


def parse_manifest(root: Path, suite: str):
    manifest = root / "tests" / f"{suite}.csv"
    rows = []
    with manifest.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            rows.append((suite, row["name"]))
    return rows


def load_single_row_csv(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}
    with path.open("r", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            return row
    return {}


def parse_compare_result(path: Path) -> dict[str, int]:
    total = 0
    passed = 0
    failed = 0
    if not path.exists():
        return {"compare_total": 0, "compare_pass": 0, "compare_fail": 0}
    with path.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            total += 1
            match = int(row["match"])
            passed += match
            failed += 1 - match
    return {"compare_total": total, "compare_pass": passed, "compare_fail": failed}


def parse_spike_trace(path: Path, min_pc: int):
    mnemonics = []
    groups = []
    classes = []
    if not path.exists():
        return Counter(), Counter(), Counter(), Counter()
    with path.open("r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            match = EXEC_RE.match(line)
            if not match:
                continue
            pc = int(match.group(1), 16)
            if pc < min_pc:
                continue
            mnemonic = canonical_mnemonic(match.group(3))
            group = classify_group(mnemonic)
            cls = classify_class(group)
            mnemonics.append(mnemonic)
            groups.append(group)
            classes.append(cls)
    return Counter(mnemonics), Counter(groups), Counter(classes), Counter(zip(classes, classes[1:]))


def main():
    ap = argparse.ArgumentParser(description="Analyze multicycle system perf outputs")
    ap.add_argument("--root", default="/home/id/rv32i_result_verify")
    ap.add_argument("--output-dir", default=None)
    ap.add_argument("--suites", nargs="+", default=["isa", "workloads"])
    ap.add_argument("--tests", nargs="*", default=[])
    ap.add_argument("--min-pc", type=lambda s: int(s, 0), default=0x0)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    output_dir = Path(args.output_dir).resolve() if args.output_dir else (root / "analysis" / "system_latest")
    selected = set(args.tests)
    output_dir.mkdir(parents=True, exist_ok=True)

    requested = []
    for suite in args.suites:
        for suite_name, test_name in parse_manifest(root, suite):
            if selected and test_name not in selected:
                continue
            requested.append((suite_name, test_name))

    run_rows = []
    mnemonic_rows = []
    class_rows = []

    for suite, test_name in requested:
        build_dir = root / "build" / "multicycle_system" / suite / test_name
        perf = load_single_row_csv(build_dir / "perf_summary.csv")
        compare = parse_compare_result(build_dir / "compare_result.csv")
        mnemonic_counts, group_counts, class_counts, class_transitions = parse_spike_trace(
            build_dir / "spike_trace.log", args.min_pc
        )
        total_instrs = sum(mnemonic_counts.values()) or 1

        row = {
            "suite": suite,
            "test": test_name,
            "status": perf.get("status", "missing"),
            "sim_cycles": int(perf.get("sim_cycles", 0) or 0),
            "dut_cycle_count": int(perf.get("dut_cycle_count", 0) or 0),
            "dut_instr_count": int(perf.get("dut_instr_count", 0) or 0),
            "cpi": float(perf.get("cpi", 0.0) or 0.0),
            "ipc": float(perf.get("ipc", 0.0) or 0.0),
            "commit_cycles": int(perf.get("commit_cycles", 0) or 0),
            "instr_done_cycles": int(perf.get("instr_done_cycles", 0) or 0),
            "mem_valid_cycles": int(perf.get("mem_valid_cycles", 0) or 0),
            "mem_wait_cycles": int(perf.get("mem_wait_cycles", 0) or 0),
            "apb_req_cycles": int(perf.get("apb_req_cycles", 0) or 0),
            "apb_wait_cycles": int(perf.get("apb_wait_cycles", 0) or 0),
            "mem_error_cycles": int(perf.get("mem_error_cycles", 0) or 0),
            "apb_error_cycles": int(perf.get("apb_error_cycles", 0) or 0),
            "compare_pass": compare["compare_pass"],
            "compare_fail": compare["compare_fail"],
            "compare_total": compare["compare_total"],
            "dynamic_instrs": sum(mnemonic_counts.values()),
            "unique_mnemonics": len(mnemonic_counts),
            "mnemonic_entropy_bits": entropy(mnemonic_counts),
            "class_entropy_bits": entropy(class_counts),
            "alu_ratio": class_counts["ALU"] / total_instrs,
            "mem_ratio": class_counts["MEM"] / total_instrs,
            "ctrl_ratio": class_counts["CTRL"] / total_instrs,
            "load_ratio": group_counts["load"] / total_instrs,
            "store_ratio": group_counts["store"] / total_instrs,
            "branch_ratio": group_counts["branch"] / total_instrs,
            "jump_ratio": group_counts["jump"] / total_instrs,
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
        }

        for src in CLASS_ORDER:
            src_total = sum(class_transitions[(src, dst)] for dst in CLASS_ORDER)
            for dst in CLASS_ORDER:
                row[f"{src.lower()}_to_{dst.lower()}_count"] = class_transitions[(src, dst)]
                row[f"{src.lower()}_to_{dst.lower()}_prob"] = (class_transitions[(src, dst)] / src_total) if src_total else 0.0
                class_rows.append({
                    "suite": suite,
                    "test": test_name,
                    "src_class": src,
                    "dst_class": dst,
                    "count": class_transitions[(src, dst)],
                    "prob": (class_transitions[(src, dst)] / src_total) if src_total else 0.0,
                })

        run_rows.append(row)

        for mnemonic, count in sorted(mnemonic_counts.items()):
            mnemonic_rows.append({
                "suite": suite,
                "test": test_name,
                "mnemonic": mnemonic,
                "count": count,
                "ratio": count / total_instrs,
                "group": classify_group(mnemonic),
                "class": classify_class(classify_group(mnemonic)),
            })

    if run_rows:
        with (output_dir / "run_metrics.csv").open("w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=list(run_rows[0].keys()))
            writer.writeheader()
            writer.writerows(run_rows)
    if mnemonic_rows:
        with (output_dir / "mnemonic_counts_long.csv").open("w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=list(mnemonic_rows[0].keys()))
            writer.writeheader()
            writer.writerows(mnemonic_rows)
    if class_rows:
        with (output_dir / "class_transitions_long.csv").open("w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=list(class_rows[0].keys()))
            writer.writeheader()
            writer.writerows(class_rows)

    print(f"saved analysis to: {output_dir}")


if __name__ == "__main__":
    main()
