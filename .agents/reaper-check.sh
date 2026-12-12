#!/usr/bin/env bash
set -euo pipefail

VERBOSE=0
for arg in "$@"; do
  case "$arg" in
    -v|--verbose) VERBOSE=1 ;;
    -h|--help) echo "usage: reaper-check [-v|--verbose]  (--verbose also lists every passing regression test)"; exit 0 ;;
    *) echo "reaper-check: unknown argument '$arg' (try --help)" >&2; exit 2 ;;
  esac
done

SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
REPO_ROOT="$(cd "$(dirname "$SCRIPT_PATH")/.." && pwd)"
cd "$REPO_ROOT"

echo "[1/5] Checking Lua syntax (luac5.4 -p)..."
LUA_COUNT=0
while IFS= read -r -d '' f; do
  luac5.4 -p "$f"
  LUA_COUNT=$((LUA_COUNT + 1))
done < <(find ReaScripts Effects tests -type f -name '*.lua' -print0)
echo "  OK ($LUA_COUNT Lua files)"

echo "[2/5] Checking LFO Maker a_/u_ generator sync..."
python3 "Effects/LFO Maker/dev/sync_gen.py" --check

echo "[3/5] Running Lua 5.4 ReaScript regression tests..."
# The suite prints a PASS line per test: show everything else (FAIL lines with their errors, the summary).
REG_STATUS=0
REG_OUT="$(lua5.4 tests/reascript_regressions.lua 2>&1)" || REG_STATUS=$?
if [ "$VERBOSE" = "1" ]; then
  printf '%s\n' "$REG_OUT"
else
  printf '%s\n' "$REG_OUT" | grep -v '^PASS ' | sed '/^$/d' || true
fi
if [ "$REG_STATUS" -ne 0 ]; then
  echo "[reaper-check] regression tests failed (exit $REG_STATUS): see the FAIL lines above." >&2
  exit "$REG_STATUS"
fi

echo "[4/5] Checking Maker Kit copies..."
bash .agents/sync-maker-kit.sh --check

echo "[5/5] Validating ReaPack package headers..."
BUNDLE_PATH="$REPO_ROOT/vendor/bundle" bundle exec reapack-index --check

echo "[reaper-check] All fast checks passed."
