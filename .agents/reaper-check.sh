#!/usr/bin/env bash
set -euo pipefail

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
lua5.4 tests/reascript_regressions.lua | tail -n 5

echo "[4/5] Checking Maker Kit copies..."
bash .agents/sync-maker-kit.sh --check

echo "[5/5] Validating ReaPack package headers..."
BUNDLE_PATH="$REPO_ROOT/vendor/bundle" bundle exec reapack-index --check

echo "[reaper-check] All fast checks passed."
