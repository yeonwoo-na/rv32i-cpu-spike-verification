#!/usr/bin/env python3
import argparse
import csv
import math
import re
from collections import Counter, defaultdict
from pathlib import Path

CLASS_ORDER = ["ALU", "MEM", "CTRL"]
GROUP_ORDER = ["alu_reg", "alu_imm", "u_type", "load", "store", "branch", "jump", "other"]

ALIASES = {
    "li": "addi",
    "mv": "addi",
    "nop": "addi",
    "jr": "jalr",
    "ret": "jalr",
    "j": "jal",
    "beqz": "beq",
    "bnez": "bne",
    "blez": "bge",
    "bgez": "bge",
    "bltz": "blt",
    "bgtz": "blt",
    "bgt": "blt",
    "ble": "bge",
    "bgtu": "bltu",
    "bleu": "bgeu",
    "seqz": "sltiu",
    "snez": "sltu",
    "sltz": "slt",
    "sgtz": "slt",
}

LOADS = {"lb", "lh", "lw", "lbu", "lhu"}
STORES = {"sb", "sh", "sw"}
BRANCHES = {"beq", "bne", "blt", "bge", "bltu", "bgeu"}
JUMPS = {"jal", "jalr"}
UTYPES = {"lui", "auipc"}
ALU_IMM = {"addi", "slti", "sltiu", "xori", "ori", "andi", "slli", "srli", "srai"}
ALU_REG = {"add", "sub", "sll", "slt", "sltu", "xor", "srl", "sra", "or", "and"}

EXEC_RE = re.compile(r"^core\s+\d+:\s+0x([0-9a-fA-F]+)\s+\(0x([0-9a-fA-F]+)\)\s+([^\s]+)")
DONE_RE = re.compile(r"DONE at cycle =\s*(\d+)")
TIMEOUT_RE = re.compile(r"TIMEOUT at cycle =\s*(\d+)")
FINISH_RE = re.compile(r"\$finish called at time :\s*(\d+)\s*ns")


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
        if count <= 0:
            continue
        p = count / total
        value -= p * math.log2(p)
    return value


def parse_manifest(root: Path, suite: str):
    tests = []
    if suite == "isa":
        manifest = root / "tests" / "regression_singlecycle_isa.csv"
        with manifest.open("r", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                enabled = row.get("enabled", "1").strip().lower()
                if enabled not in ("1", "true", "yes"):
                    continue
                tests.append((suite, row["name"]))
    elif suite == "workloads":
        manifest = root / "tests" / "workloads.csv"
        with manifest.open("r", encoding="utf-8") as f:
            for row in csv.DictReader(f):
                tests.append((suite, row["name"]))
    else:
        raise ValueError(f"unsupported suite: {suite}")
    return tests


def parse_xsim_log(path: Path):
    result = {
        "sim_status": "missing",
        "rtl_cycles": 0,
        "finish_time_ns": 0,
    }
    if not path.exists():
        return result
    done_cycle = None
    timeout_cycle = None
    finish_time_ns = 0
    with path.open("r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            m = DONE_RE.search(line)
            if m:
                done_cycle = int(m.group(1))
            m = TIMEOUT_RE.search(line)
            if m:
                timeout_cycle = int(m.group(1))
            m = FINISH_RE.search(line)
            if m:
                finish_time_ns = int(m.group(1))
    if done_cycle is not None:
        result["sim_status"] = "done"
        result["rtl_cycles"] = done_cycle
    elif timeout_cycle is not None:
        result["sim_status"] = "timeout"
        result["rtl_cycles"] = timeout_cycle
    else:
        result["sim_status"] = "unknown"
        result["rtl_cycles"] = 0
    result["finish_time_ns"] = finish_time_ns
    return result


def parse_compare_result(path: Path):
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


def parse_hw_results(path: Path):
    last_value = 0
    result_words = 0
    if not path.exists():
        return {"result_words": 0, "done_flag_seen": 0}
    with path.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            addr_text = row["address"].strip()
            if not addr_text.lower().startswith("0x"):
                continue
            result_words += 1
            value = row["value"].strip()
            last_value = int(value, 16) if value.startswith("0x") else int(value, 0)
    return {"result_words": result_words, "done_flag_seen": int(last_value == 0xDEADBEEF)}


def parse_instr_trace(path: Path):
    trace_rows = 0
    unique_pcs = set()
    last_time_ns = 0
    if not path.exists():
        return {"trace_rows": 0, "trace_unique_pcs": 0, "trace_last_time_ns": 0}
    with path.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            trace_rows += 1
            unique_pcs.add(row["PC"].strip().lower())
            last_time_ns = int(row["Time(ns)"].strip())
    return {
        "trace_rows": trace_rows,
        "trace_unique_pcs": len(unique_pcs),
        "trace_last_time_ns": last_time_ns,
    }


def parse_commit_log(path: Path):
    commit_rows = 0
    if not path.exists():
        return {"rtl_commit_rows": 0}
    with path.open("r", encoding="utf-8") as f:
        for line in f:
            if not line.strip() or line.startswith("#"):
                continue
            commit_rows += 1
    return {"rtl_commit_rows": commit_rows}


def parse_spike_trace(path: Path, min_pc: int):
    mnemonics = []
    groups = []
    classes = []
    pcs = []
    if not path.exists():
        return {
            "dynamic_instrs": 0,
            "unique_mnemonics": 0,
            "spike_unique_pcs": 0,
            "mnemonic_entropy_bits": 0.0,
            "class_entropy_bits": 0.0,
            "mnemonic_self_transition_ratio": 0.0,
            "class_self_transition_ratio": 0.0,
            "mnemonic_counts": Counter(),
            "group_counts": Counter(),
            "class_counts": Counter(),
            "mnemonic_transitions": Counter(),
            "class_transitions": Counter(),
        }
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
            pcs.append(pc)

    mnemonic_counts = Counter(mnemonics)
    group_counts = Counter(groups)
    class_counts = Counter(classes)
    mnemonic_transitions = Counter(zip(mnemonics, mnemonics[1:]))
    class_transitions = Counter(zip(classes, classes[1:]))

    total_transitions = max(len(mnemonics) - 1, 0)
    mnemonic_self = sum(1 for a, b in zip(mnemonics, mnemonics[1:]) if a == b)
    class_self = sum(1 for a, b in zip(classes, classes[1:]) if a == b)

    return {
        "dynamic_instrs": len(mnemonics),
        "unique_mnemonics": len(mnemonic_counts),
        "spike_unique_pcs": len(set(pcs)),
        "mnemonic_entropy_bits": entropy(mnemonic_counts),
        "class_entropy_bits": entropy(class_counts),
        "mnemonic_self_transition_ratio": (mnemonic_self / total_transitions) if total_transitions else 0.0,
        "class_self_transition_ratio": (class_self / total_transitions) if total_transitions else 0.0,
        "mnemonic_counts": mnemonic_counts,
        "group_counts": group_counts,
        "class_counts": class_counts,
        "mnemonic_transitions": mnemonic_transitions,
        "class_transitions": class_transitions,
    }


def minmax_normalize(rows, numeric_fields):
    mins = {}
    maxs = {}
    for field in numeric_fields:
        values = [float(row[field]) for row in rows]
        mins[field] = min(values) if values else 0.0
        maxs[field] = max(values) if values else 0.0
    normalized = []
    for row in rows:
        out = dict(row)
        for field in numeric_fields:
            value = float(row[field])
            low = mins[field]
            high = maxs[field]
            out[field] = 0.0 if math.isclose(low, high) else (value - low) / (high - low)
        normalized.append(out)
    return normalized


def write_csv(path: Path, fieldnames, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        for row in rows:
            writer.writerow(row)


def main():
    ap = argparse.ArgumentParser(description="Collect performance and Markov-analysis parameters from existing build outputs")
    ap.add_argument("--root", default="/home/id/rv32i_result_verify")
    ap.add_argument("--build-root", default="/mnt/c/rv32i_verify_runs")
    ap.add_argument("--output-dir", default=None)
    ap.add_argument("--cores", nargs="+", default=["singlecycle", "multicycle"])
    ap.add_argument("--suites", nargs="+", default=["isa", "workloads"])
    ap.add_argument("--tests", nargs="*", default=[])
    ap.add_argument("--min-pc", type=lambda s: int(s, 0), default=0x80000000)
    args = ap.parse_args()

    root = Path(args.root).resolve()
    build_root = Path(args.build_root).resolve()
    if not args.output_dir:
        raise SystemExit("--output-dir is required")
    output_dir = Path(args.output_dir).resolve()
    selected_tests = set(args.tests)

    requested = []
    for suite in args.suites:
        for suite_name, test_name in parse_manifest(root, suite):
            if selected_tests and test_name not in selected_tests:
                continue
            requested.append((suite_name, test_name))

    rows = []
    mnemonic_count_rows = []
    mnemonic_transition_rows = []
    class_transition_rows = []

    for core in args.cores:
        for suite, test_name in requested:
            build_dir = build_root / core_output_dir(core) / suite / test_name
            xsim = parse_xsim_log(build_dir / "xsim.log")
            compare = parse_compare_result(build_dir / "compare_result.csv")
            hw = parse_hw_results(build_dir / "hw_results.csv")
            trace = parse_instr_trace(build_dir / "instr_trace.csv")
            commit = parse_commit_log(build_dir / "rtl_commit.log")
            spike = parse_spike_trace(build_dir / "spike_trace.log", args.min_pc)

            dynamic_instrs = spike["dynamic_instrs"]
            rtl_cycles = xsim["rtl_cycles"]
            group_counts = spike["group_counts"]
            class_counts = spike["class_counts"]
            total_instrs = dynamic_instrs if dynamic_instrs else 1

            row = {
                "core": core,
                "suite": suite,
                "test": test_name,
                "sim_status": xsim["sim_status"],
                "done_flag_seen": hw["done_flag_seen"],
                "compare_pass": compare["compare_pass"],
                "compare_fail": compare["compare_fail"],
                "compare_total": compare["compare_total"],
                "result_words": hw["result_words"],
                "rtl_cycles": rtl_cycles,
                "finish_time_ns": xsim["finish_time_ns"],
                "trace_rows": trace["trace_rows"],
                "trace_unique_pcs": trace["trace_unique_pcs"],
                "trace_last_time_ns": trace["trace_last_time_ns"],
                "rtl_commit_rows": commit["rtl_commit_rows"],
                "dynamic_instrs": dynamic_instrs,
                "unique_mnemonics": spike["unique_mnemonics"],
                "spike_unique_pcs": spike["spike_unique_pcs"],
                "cpi": (rtl_cycles / dynamic_instrs) if dynamic_instrs else 0.0,
                "ipc": (dynamic_instrs / rtl_cycles) if rtl_cycles else 0.0,
                "commit_per_instr": (commit["rtl_commit_rows"] / dynamic_instrs) if dynamic_instrs else 0.0,
                "mnemonic_entropy_bits": spike["mnemonic_entropy_bits"],
                "class_entropy_bits": spike["class_entropy_bits"],
                "mnemonic_self_transition_ratio": spike["mnemonic_self_transition_ratio"],
                "class_self_transition_ratio": spike["class_self_transition_ratio"],
                "alu_instrs": class_counts["ALU"],
                "mem_instrs": class_counts["MEM"],
                "ctrl_instrs": class_counts["CTRL"],
                "alu_ratio": class_counts["ALU"] / total_instrs,
                "mem_ratio": class_counts["MEM"] / total_instrs,
                "ctrl_ratio": class_counts["CTRL"] / total_instrs,
                "alu_reg_instrs": group_counts["alu_reg"],
                "alu_imm_instrs": group_counts["alu_imm"],
                "u_type_instrs": group_counts["u_type"],
                "load_instrs": group_counts["load"],
                "store_instrs": group_counts["store"],
                "branch_instrs": group_counts["branch"],
                "jump_instrs": group_counts["jump"],
                "other_instrs": group_counts["other"],
                "load_ratio": group_counts["load"] / total_instrs,
                "store_ratio": group_counts["store"] / total_instrs,
                "branch_ratio": group_counts["branch"] / total_instrs,
                "jump_ratio": group_counts["jump"] / total_instrs,
            }

            for src in CLASS_ORDER:
                src_total = sum(spike["class_transitions"][(src, dst)] for dst in CLASS_ORDER)
                for dst in CLASS_ORDER:
                    count = spike["class_transitions"][(src, dst)]
                    row[f"{src.lower()}_to_{dst.lower()}_count"] = count
                    row[f"{src.lower()}_to_{dst.lower()}_prob"] = (count / src_total) if src_total else 0.0
                    class_transition_rows.append({
                        "core": core,
                        "suite": suite,
                        "test": test_name,
                        "src_class": src,
                        "dst_class": dst,
                        "count": count,
                        "prob": (count / src_total) if src_total else 0.0,
                    })

            rows.append(row)

            for mnemonic, count in sorted(spike["mnemonic_counts"].items()):
                mnemonic_count_rows.append({
                    "core": core,
                    "suite": suite,
                    "test": test_name,
                    "mnemonic": mnemonic,
                    "count": count,
                    "ratio": count / total_instrs,
                    "group": classify_group(mnemonic),
                    "class": classify_class(classify_group(mnemonic)),
                })

            transition_totals = defaultdict(int)
            for (src, dst), count in spike["mnemonic_transitions"].items():
                transition_totals[src] += count
            for (src, dst), count in sorted(spike["mnemonic_transitions"].items()):
                mnemonic_transition_rows.append({
                    "core": core,
                    "suite": suite,
                    "test": test_name,
                    "src_mnemonic": src,
                    "dst_mnemonic": dst,
                    "count": count,
                    "prob": (count / transition_totals[src]) if transition_totals[src] else 0.0,
                    "src_group": classify_group(src),
                    "dst_group": classify_group(dst),
                    "src_class": classify_class(classify_group(src)),
                    "dst_class": classify_class(classify_group(dst)),
                })

    rows.sort(key=lambda r: (r["suite"], r["test"], r["core"]))

    run_fieldnames = list(rows[0].keys()) if rows else []
    write_csv(output_dir / "run_metrics.csv", run_fieldnames, rows)

    pcp_fields = [
        "core", "suite", "test", "sim_status", "rtl_cycles", "dynamic_instrs", "cpi", "ipc",
        "unique_mnemonics", "spike_unique_pcs", "rtl_commit_rows", "alu_ratio", "mem_ratio",
        "ctrl_ratio", "load_ratio", "store_ratio", "branch_ratio", "jump_ratio",
        "mnemonic_entropy_bits", "class_entropy_bits", "class_self_transition_ratio",
    ]
    pcp_rows = [{k: row[k] for k in pcp_fields} for row in rows]
    write_csv(output_dir / "pcp_primary.csv", pcp_fields, pcp_rows)

    numeric_pcp_fields = [field for field in pcp_fields if field not in {"core", "suite", "test", "sim_status"}]
    pcp_norm_rows = minmax_normalize(pcp_rows, numeric_pcp_fields)
    write_csv(output_dir / "pcp_primary_normalized.csv", pcp_fields, pcp_norm_rows)

    write_csv(output_dir / "mnemonic_counts_long.csv", ["core", "suite", "test", "mnemonic", "count", "ratio", "group", "class"], mnemonic_count_rows)
    write_csv(output_dir / "mnemonic_transitions_long.csv", ["core", "suite", "test", "src_mnemonic", "dst_mnemonic", "count", "prob", "src_group", "dst_group", "src_class", "dst_class"], mnemonic_transition_rows)
    write_csv(output_dir / "class_transitions_long.csv", ["core", "suite", "test", "src_class", "dst_class", "count", "prob"], class_transition_rows)

    compare_rows = []
    indexed = {(row["suite"], row["test"], row["core"]): row for row in rows}
    suite_tests = sorted({(row["suite"], row["test"]) for row in rows})
    for suite, test_name in suite_tests:
        left = indexed.get((suite, test_name, "singlecycle"))
        right = indexed.get((suite, test_name, "multicycle"))
        if not left or not right:
            continue
        single_cycles = float(left["rtl_cycles"])
        multi_cycles = float(right["rtl_cycles"])
        compare_rows.append({
            "suite": suite,
            "test": test_name,
            "single_cycles": int(single_cycles),
            "multicycle_cycles": int(multi_cycles),
            "cycle_ratio_multi_over_single": (multi_cycles / single_cycles) if single_cycles else 0.0,
            "cycle_delta_multi_minus_single": int(multi_cycles - single_cycles),
            "single_cpi": left["cpi"],
            "multicycle_cpi": right["cpi"],
            "cpi_ratio_multi_over_single": (right["cpi"] / left["cpi"]) if left["cpi"] else 0.0,
            "dynamic_instrs": left["dynamic_instrs"],
            "single_done": left["done_flag_seen"],
            "multicycle_done": right["done_flag_seen"],
            "single_compare_fail": left["compare_fail"],
            "multicycle_compare_fail": right["compare_fail"],
            "single_alu_ratio": left["alu_ratio"],
            "single_mem_ratio": left["mem_ratio"],
            "single_ctrl_ratio": left["ctrl_ratio"],
        })
    if compare_rows:
        write_csv(output_dir / "core_compare.csv", list(compare_rows[0].keys()), compare_rows)

    print(f"saved analysis to: {output_dir}")
    print(f"run rows: {len(rows)}")
    print("recommended plots:")
    print(f"- PCP primary data: {output_dir / 'pcp_primary.csv'}")
    print(f"- PCP normalized data: {output_dir / 'pcp_primary_normalized.csv'}")
    print(f"- 3-class transition heatmap: {output_dir / 'class_transitions_long.csv'}")
    print(f"- core compare table: {output_dir / 'core_compare.csv'}")


if __name__ == "__main__":
    main()
def core_output_dir(core: str) -> str:
    if core == "singlecycle":
        return "compare_singlecycle"
    if core == "multicycle":
        return "compare_multicycle"
    return core
