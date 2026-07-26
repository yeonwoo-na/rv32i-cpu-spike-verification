#!/usr/bin/env python3
import argparse
import csv
import subprocess
from pathlib import Path


def main() -> int:
    ap = argparse.ArgumentParser(description="Run regression manifest")
    ap.add_argument("--core", required=True, choices=["singlecycle", "multicycle"])
    ap.add_argument("--manifest", required=True)
    args = ap.parse_args()

    root = Path(__file__).resolve().parent.parent
    manifest = Path(args.manifest)
    if not manifest.is_absolute():
        manifest = root / manifest

    total = 0
    passed = 0

    with manifest.open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if row.get("enabled", "1") not in ("1", "true", "TRUE", "yes", "YES"):
                continue
            total += 1
            suite = row["suite"]
            name = row["name"]
            print(f"\n>>> [{args.core}] {suite}/{name}")
            rc = subprocess.call([
                str(root / "scripts" / "run_test.sh"),
                args.core,
                suite,
                name,
            ])
            if rc == 0:
                passed += 1
            else:
                print(f"FAIL: {suite}/{name} rc={rc}")

    print("\n" + "=" * 60)
    print(f"REGRESSION DONE: pass {passed} / total {total}")
    print("=" * 60)
    return 0 if passed == total else 1


if __name__ == "__main__":
    raise SystemExit(main())
