#!/usr/bin/env bash
# Copies the shared Maker Kit (Effects/Maker Kit/*.jsfx-inc) into every plugin folder that uses it.
# ReaPack installs each JSFX package on its own, so each package ships its own identical copy.
#   sync-maker-kit.sh          refresh the copies
#   sync-maker-kit.sh --check  fail if any copy differs from the source (used by reaper-check)
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
KIT="$ROOT/Effects/Maker Kit"
check=0; [[ "${1:-}" == "--check" ]] && check=1
bad=0
for f in "$KIT"/*.jsfx-inc; do
  name="$(basename "$f")"
  # a plugin folder gets a copy when one of its .jsfx files imports this file
  for dir in "$ROOT"/Effects/*/; do
    u="$(basename "$dir")"
    [[ "$u" == "Maker Kit" ]] && continue
    grep -qs "^import $name" "$dir"*.jsfx || continue
    dst="$dir$name"
    if (( check )); then
      if ! cmp -s "$f" "$dst"; then echo "maker kit: $u/$name is out of date (run .agents/sync-maker-kit.sh)"; bad=1; fi
    else
      cp "$f" "$dst"
    fi
  done
done
# the Maker Service (Effects/Maker Kit/service/) goes to every plugin folder that has a "tRoshan_* - Link service.lua"
SVC="$KIT/service"
while IFS= read -r -d '' f; do
  rel="${f#"$SVC"/}"
  for dir in "$ROOT"/Effects/*/; do
    u="$(basename "$dir")"
    [[ "$u" == "Maker Kit" ]] && continue
    compgen -G "${dir}tRoshan_* - Link service.lua" > /dev/null || continue
    dst="$dir$rel"
    if (( check )); then
      if ! cmp -s "$f" "$dst"; then echo "maker kit: $u/$rel is out of date (run .agents/sync-maker-kit.sh)"; bad=1; fi
    else
      mkdir -p "$(dirname "$dst")"; cp "$f" "$dst"
    fi
  done
done < <(find "$SVC" -type f -name '*.lua' -print0)
(( check )) && (( bad == 0 )) && echo "maker kit: copies match"
exit $bad
