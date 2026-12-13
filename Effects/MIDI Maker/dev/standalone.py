"""Build an independently installable MIDI Maker pilot from the ReaPack sources."""

import argparse
from pathlib import Path
import re


PACKAGE = Path(__file__).resolve().parents[1]
FILENAME = "MIDI-Maker-Pilot.jsfx"


def build():
    source = (PACKAGE / "midi_maker.jsfx").read_text(encoding="utf-8")
    header, body = source.split("\n@init\n", 1)
    version = re.search(r"^//version: (\S+)$", header, re.MULTILINE).group(1)
    header = header.replace("desc:MIDI Maker\n", f"desc:MIDI Maker {version} (Pilot)\n", 1)
    header = re.sub(r"^//provides:\n(?://  .+\n)+", "", header, flags=re.MULTILINE)

    # Both imports contribute only @init code. Keep one section in the export
    # and fail explicitly if the kit ever introduces another processing stage.
    imports = re.findall(r"^import (.+)$", header, re.MULTILINE)
    if imports != ["maker_kit.jsfx-inc", "maker_undo.jsfx-inc"]:
        raise ValueError(f"Unexpected MIDI Maker imports: {imports}")
    parts = [re.sub(r"^import .+\n?", "", header, flags=re.MULTILINE).rstrip(), "@init"]
    for name in imports:
        module = (PACKAGE / name).read_text(encoding="utf-8")
        if re.findall(r"^@.*$", module, re.MULTILINE) != ["@init"] or re.search(r"^import ", module, re.MULTILINE):
            raise ValueError(f"Cannot inline {name}")
        parts.append(f"// {name}\n" + module.split("\n@init\n", 1)[1])
    parts.append("// MIDI Maker\n" + body)
    return "\n".join(parts)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Export directory outside the plugin source")
    output = parser.parse_args().directory.resolve() / FILENAME
    if PACKAGE in output.parents:
        parser.error("Choose an export directory outside the MIDI Maker source folder")
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(build().encode("utf-8"))
    print(output)
