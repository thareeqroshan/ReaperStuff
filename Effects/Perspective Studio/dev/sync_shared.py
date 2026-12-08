#!/usr/bin/env python3
"""Regenerates the @gfx UI-thread copy (u_) of shared Perspective Studio math from the audio copy (a_).

EEL2 function locals are static per function definition, so @block and @gfx must never call
the same helper functions or mutate the same globals. Everything between //@@SHARED_BEGIN and
//@@SHARED_END uses the `a_` prefix and is mirrored with the `u_` prefix between
//@@UI_COPY_BEGIN and //@@UI_COPY_END.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

SHARED_BEGIN = "//@@SHARED_BEGIN"
SHARED_END = "//@@SHARED_END"
UI_BEGIN = "//@@UI_COPY_BEGIN"
UI_END = "//@@UI_COPY_END"


def transform_shared_to_ui(block: str) -> str:
    return re.sub(r"\ba_(\w+)\b", r"u_\1", block)


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync Perspective Studio u_ shared math from a_")
    parser.add_argument("--check", action="store_true", help="Exit 1 if u_ block is out of sync")
    parser.add_argument("path", nargs="?", default="", help="Optional path to perspective_studio.jsfx")
    args = parser.parse_args()

    jsfx_path = (
        Path(args.path)
        if args.path
        else (Path(__file__).resolve().parent.parent / "perspective_studio.jsfx")
    )
    if not jsfx_path.exists():
        print(f"error: file not found: {jsfx_path}", file=sys.stderr)
        return 1

    text = jsfx_path.read_text(encoding="utf-8")
    s0 = text.find(SHARED_BEGIN)
    s1 = text.find(SHARED_END)
    u0 = text.find(UI_BEGIN)
    u1 = text.find(UI_END)
    if s0 < 0 or s1 <= s0 or u0 <= s1 or u1 <= u0:
        print(f"error: shared markers not found or out of order in {jsfx_path}", file=sys.stderr)
        return 1

    shared_body = text[s0 + len(SHARED_BEGIN) : s1]
    ui_line_end = text.find("\n", u0)
    if ui_line_end < 0 or ui_line_end > u1:
        print("error: malformed //@@UI_COPY_BEGIN line", file=sys.stderr)
        return 1

    ui_body = transform_shared_to_ui(shared_body)
    new_text = text[: ui_line_end + 1] + ui_body.lstrip("\n") + text[u1:]

    if new_text != text:
        if args.check:
            print(f"error: u_ shared copy in {jsfx_path} is out of sync with a_", file=sys.stderr)
            return 1
        jsfx_path.write_text(new_text, encoding="utf-8")
        fn_count = len(re.findall(r"(?m)^function u_", ui_body))
        print(f"u_ shared math regenerated ({fn_count} functions)")
    else:
        print("u_ shared math already in sync")
    return 0


if __name__ == "__main__":
    sys.exit(main())
