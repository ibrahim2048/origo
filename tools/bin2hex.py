#!/usr/bin/env python3
"""Convert a raw binary firmware image into one 32-bit hex word per line."""
import sys


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: bin2hex.py input.bin [word_count]", file=sys.stderr)
        return 2

    data = open(sys.argv[1], "rb").read()
    words = len(sys.argv) > 2 and int(sys.argv[2]) or None

    if len(data) % 4:
        data += b"\x00" * (4 - len(data) % 4)

    lines = []
    for i in range(0, len(data), 4):
        if words is not None and len(lines) >= words:
            break
        word = int.from_bytes(data[i:i + 4], "little")
        lines.append(f"{word:08x}")

    if words is not None:
        lines.extend(["00000013"] * (words - len(lines)))

    sys.stdout.write("\n".join(lines) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
