#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAPER_HOME="$HOME/.local/share/reaper-cloud"
REAPER_DIR="$REAPER_HOME/reaper_linux_x86_64/REAPER"
JSAPI_PATH="$REAPER_HOME/UserPlugins/reaper_js_ReaScriptAPI64.so"
JSAPI_VERSION="1.310"

# Ensure non-interactive bash shells inherit PATH additions from ~/.bashrc
if [ -f "$HOME/.bashrc" ]; then
  sed -i '/case \$- in/,/esac/d' "$HOME/.bashrc" 2>/dev/null || true
fi
mkdir -p "$HOME/.local/bin" "$REAPER_HOME/UserPlugins"
grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$HOME/.local/bin:$PATH"

# Install required Linux packages (idempotent check)
MISSING_PKGS=()
for pkg in lua5.4 xvfb openbox xdotool wmctrl x11-utils imagemagick ruby-dev libsqlite3-dev pkg-config; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PKGS+=("$pkg")
  fi
done
if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
  echo "[setup] installing apt packages: ${MISSING_PKGS[*]}"
  sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${MISSING_PKGS[@]}"
fi

# Download portable REAPER Linux x86_64 (cached under ~/.local/share/reaper-cloud)
if [ ! -x "$REAPER_DIR/reaper" ]; then
  REAPER_REL=$(curl -fsSL https://www.reaper.fm/download.php | grep -oE 'files/7\.x/reaper[0-9]+_linux_x86_64\.tar\.xz' | head -n 1)
  if [ -z "$REAPER_REL" ]; then
    echo "[setup] error: could not resolve REAPER Linux x86_64 tarball URL" >&2
    exit 1
  fi
  echo "[setup] downloading https://www.reaper.fm/$REAPER_REL"
  TMP_TAR="$(mktemp /tmp/reaper-XXXXXX.tar.xz)"
  curl -fsSL "https://www.reaper.fm/$REAPER_REL" -o "$TMP_TAR"
  tar -xf "$TMP_TAR" -C "$REAPER_HOME"
  rm -f "$TMP_TAR"
fi

# Download Linux x86_64 js_ReaScriptAPI extension
if [ ! -f "$JSAPI_PATH" ]; then
  echo "[setup] downloading reaper_js_ReaScriptAPI64.so v${JSAPI_VERSION}"
  curl -fsSL "https://github.com/juliansader/ReaExtensions/raw/master/js_ReaScriptAPI/v${JSAPI_VERSION}/reaper_js_ReaScriptAPI64.so" -o "$JSAPI_PATH"
fi

# Install Bundler gems for reapack-index --check
if [ -f "$REPO_ROOT/Gemfile" ] && command -v bundle >/dev/null 2>&1; then
  (
    cd "$REPO_ROOT"
    BUNDLE_PATH="$REPO_ROOT/vendor/bundle" bundle check >/dev/null 2>&1 || \
      BUNDLE_PATH="$REPO_ROOT/vendor/bundle" bundle install --jobs 2
  )
fi

# Link convenient CLI entrypoints onto PATH
chmod +x "$REPO_ROOT/Effects/LFO Maker/dev/sandbox.py" "$REPO_ROOT/Effects/LFO Maker/dev/sync_gen.py"
ln -sfn "$REPO_ROOT/Effects/LFO Maker/dev/sandbox.py" "$HOME/.local/bin/reaper-sandbox"
ln -sfn "$REPO_ROOT/Effects/LFO Maker/dev/sync_gen.py" "$HOME/.local/bin/sync-lfo-gen"

echo "[setup] cloud REAPER environment ready."
echo "  - Lua regressions: lua5.4 tests/reascript_regressions.lua"
echo "  - ReaPack check:   BUNDLE_PATH=vendor/bundle bundle exec reapack-index --check"
echo "  - LFO generator:   sync-lfo-gen"
echo "  - REAPER sandbox:  reaper-sandbox --tests t_basic,t_timing --jobs 2"
