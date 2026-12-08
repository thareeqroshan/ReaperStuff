#!/usr/bin/env python3
"""Cross-platform port of Effects/LFO Maker/dev/sync_gen.ps1.

Regenerates the window copy (u_) of the LFO Maker generator from the audio copy (a_).
Usage: sync_gen.py [--check] [path/to/lfo_maker.jsfx]
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync LFO Maker u_ generator from a_ generator")
    parser.add_argument("--check", action="store_true", help="Exit 1 if u_ is out of sync without modifying the file")
    parser.add_argument("path", nargs="?", default="", help="Path to lfo_maker.jsfx")
    args = parser.parse_args()

    path = Path(args.path) if args.path else (Path(__file__).resolve().parent.parent / "lfo_maker.jsfx")
    if not path.exists():
        print(f"error: file not found: {path}", file=sys.stderr)
        return 1

    raw = path.read_bytes()
    s = raw.decode("utf-8")
    a0 = s.find("function a_rnd(")
    u0 = s.find("function u_rnd(")
    u1 = s.find("// ---------- lane settings")
    if a0 < 0 or u0 <= a0 or u1 <= u0:
        print(f"error: generator markers not found in {path}", file=sys.stderr)
        return 1

    a_block = s[a0:u0]
    u_block = re.sub(r"\ba_(\w+)\(", r"u_\1(", a_block)
    new_s = s[:u0] + u_block + s[u1:]

    if new_s != s:
        if args.check:
            print(f"error: u_ generator in {path} is out of sync with a_ (run sync-lfo-gen)", file=sys.stderr)
            return 1
        path.write_bytes(new_s.encode("utf-8"))
        count = len(re.findall(r"(?m)^function a_", a_block))
        print(f"u_ generator regenerated ({count} functions)")
    else:
        print("u_ generator already in sync")
    return 0


if __name__ == "__main__":
    sys.exit(main())
