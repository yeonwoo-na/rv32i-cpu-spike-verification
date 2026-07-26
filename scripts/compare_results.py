#!/usr/bin/env python3
import argparse
import csv
from pathlib import Path


def parse_int_auto(s: str) -> int:
    s = s.strip()
    if not s:
        return 0

    try:
        return int(s, 0)
    except ValueError:
        pass

    hexchars = set("0123456789abcdefABCDEF")
    if all(c in hexchars for c in s):
        return int(s, 16)

    raise ValueError(f"cannot parse integer value: {s!r}")


def load_csv(path: Path):
    rows = {}
    with path.open("r", encoding="utf-8") as f:
        r = csv.DictReader(f)
        for row in r:
            addr_text = row["address"].strip()
            if not addr_text.lower().startswith("0x"):
                continue
            addr = parse_int_auto(addr_text)
            value = parse_int_auto(row["value"])
            rows[addr] = value & 0xffffffff
    return rows


def main() -> int:
    ap = argparse.ArgumentParser(description="Compare spike result buffer and rtl result buffer")
    ap.add_argument("spike_log")
    ap.add_argument("rtl_csv")
    ap.add_argument("output_csv")
    ap.add_argument("--result-base", type=lambda s: int(s, 0), default=None)
    ap.add_argument("--spike-result-base", type=lambda s: int(s, 0), default=None)
    ap.add_argument("--rtl-result-base", type=lambda s: int(s, 0), default=None)
    ap.add_argument("--result-words", type=int, default=16)
    ap.add_argument("--done-flag", type=lambda s: int(s, 0), default=0xDEADBEEF)
    args = ap.parse_args()

    default_base = 0x80002000
    spike_result_base = args.spike_result_base if args.spike_result_base is not None else (
        args.result_base if args.result_base is not None else default_base
    )
    rtl_result_base = args.rtl_result_base if args.rtl_result_base is not None else (
        args.result_base if args.result_base is not None else default_base
    )

    tmp_spike = Path(args.output_csv).with_suffix(".spike.csv")

    from subprocess import run
    cmd = [
        "python3", str(Path(__file__).with_name("extract_spike_results.py")),
        args.spike_log, str(tmp_spike),
        "--result-base", hex(spike_result_base),
        "--result-words", str(args.result_words),
    ]
    rc = run(cmd).returncode
    if rc != 0:
        raise SystemExit(rc)

    spike = load_csv(tmp_spike)
    rtl = load_csv(Path(args.rtl_csv))

    spike_addrs = [spike_result_base + i * 4 for i in range(args.result_words)]
    rtl_addrs = [rtl_result_base + i * 4 for i in range(args.result_words)]
    passed = 0
    failed = 0
    done_ok = False

    with Path(args.output_csv).open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["address", "spike", "rtl", "match"])
        for spike_addr, rtl_addr in zip(spike_addrs, rtl_addrs):
            sv = spike.get(spike_addr, 0)
            rv = rtl.get(rtl_addr, 0)
            match = int(sv == rv)
            passed += match
            failed += (1 - match)
            w.writerow([f"0x{rtl_addr:08x}", f"0x{sv:08x}", f"0x{rv:08x}", match])

        done_ok = rtl.get(rtl_addrs[-1], 0) == (args.done_flag & 0xffffffff)

    print("=" * 50)
    print(" Spike Result Buffer vs RTL Result Buffer")
    print(f" Total : {len(rtl_addrs)}")
    print(f" PASS  : {passed}")
    print(f" FAIL  : {failed}")
    print(f" DONE  : {'YES' if done_ok else 'NO'}")
    print("=" * 50)

    if failed == 0 and done_ok:
        print(" All compared result words match and DONE flag is present.")
    elif failed == 0:
        print(" Result words match, but DONE flag is missing.")
    else:
        print(" Result buffer mismatch detected.")

    print()
    print(f" saved: {args.output_csv}")

    return 0 if (failed == 0 and done_ok) else 1


if __name__ == "__main__":
    raise SystemExit(main())
