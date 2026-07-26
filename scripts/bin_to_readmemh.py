#!/usr/bin/env python3
import argparse
from pathlib import Path


def main() -> int:
    ap = argparse.ArgumentParser(description="Convert raw binary to readmemh word image")
    ap.add_argument("input_bin")
    ap.add_argument("output_mem")
    ap.add_argument("--word-bytes", type=int, default=4)
    args = ap.parse_args()

    inp = Path(args.input_bin)
    out = Path(args.output_mem)
    data = inp.read_bytes()

    word_bytes = args.word_bytes
    if word_bytes <= 0:
        raise SystemExit("word-bytes must be > 0")

    padded_len = ((len(data) + word_bytes - 1) // word_bytes) * word_bytes
    data += b"\x00" * (padded_len - len(data))

    with out.open("w", encoding="utf-8") as f:
        f.write("@00000000\n")
        for i in range(0, len(data), word_bytes):
            chunk = data[i:i + word_bytes]
            # Little-endian memory image to 32-bit word hex
            value = int.from_bytes(chunk, byteorder="little", signed=False)
            f.write(f"{value:08x}\n")

    print(f"변환 완료: {len(data) // word_bytes} words -> {out}")
    print("  address mode : rebased")
    print("  mem start    : @00000000")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
