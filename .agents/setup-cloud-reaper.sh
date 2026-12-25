#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAPER_HOME="$HOME/.local/share/reaper-cloud"
REAPER_DIR="$REAPER_HOME/reaper_linux_x86_64/REAPER"
PLUGINS_DIR="$REAPER_HOME/UserPlugins"
# Pinned versions + SHA-256 so every container gets identical, verified binaries.
# Override REAPER_VERSION (e.g. 787) to try a newer build; set REAPER_SHA256="" to skip the check.
REAPER_VERSION="${REAPER_VERSION:-786}"
REAPER_SHA256="${REAPER_SHA256-c2f9d8616bd1dc6175993b82451e1c6e352c6761e7ae6d72400a3f3dfb03bedb}"
# REAPER_SETUP_MINIMAL=1: only what headless JSFX/ReaScript runs need (no Ruby/ReaPack tooling, no ReaImGui)
MINIMAL="${REAPER_SETUP_MINIMAL:-0}"
JSAPI_SHA256="5b06fd605ebcfed82cea39dabec180fa9905edc58a0d08c629d0672eba5f49ae"
IMGUI_SHA256="b967a30b356f1c689ab457f2ce393b936267e4287939ece616e10d74399e2997"
JSAPI_VERSION="1.310"
JSAPI_PATH="$PLUGINS_DIR/reaper_js_ReaScriptAPI64.so"
IMGUI_VERSION="0.10.0.5"
IMGUI_PATH="$PLUGINS_DIR/reaper_imgui-x86_64.so"

# fetch URL DEST [SHA256]: download with retries, verify the checksum when one is given
fetch() {
  local url="$1" dest="$2" sum="${3:-}" tmp
  tmp="$(mktemp "${dest}.XXXXXX")"
  curl -fsSL --retry 3 --retry-delay 2 "$url" -o "$tmp"
  if [ -n "$sum" ] && ! echo "$sum  $tmp" | sha256sum -c --status; then
    echo "[setup] error: checksum mismatch for $url" >&2
    rm -f "$tmp"; return 1
  fi
  mv "$tmp" "$dest"
}

# Enforce repo owner's Git commit identity (matches connected GitHub account)
git config --global user.name "thareeqroshan"
git config --global user.email "11257387+thareeqroshan@users.noreply.github.com"

# Ensure non-interactive bash shells inherit PATH additions from ~/.bashrc
if [ -f "$HOME/.bashrc" ]; then
  sed -i '/case \$- in/,/esac/d' "$HOME/.bashrc" 2>/dev/null || true
fi
mkdir -p "$HOME/.local/bin" "$PLUGINS_DIR"
grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$HOME/.local/bin:$PATH"

# Install required Linux packages (idempotent check)
MISSING_PKGS=()
PKGS=(lua5.4 xvfb openbox xdotool wmctrl x11-utils imagemagick)
[ "$MINIMAL" = "1" ] || PKGS+=(ruby-dev libsqlite3-dev pkg-config)
for pkg in "${PKGS[@]}"; do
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
# www.reaper.fm redirects the tarball to dlcf.reaper.fm: both hosts must be allowed.
if [ ! -x "$REAPER_DIR/reaper" ]; then
  echo "[setup] downloading REAPER ${REAPER_VERSION} (linux x86_64)"
  TMP_TAR="/tmp/reaper${REAPER_VERSION}_linux_x86_64.tar.xz"
  fetch "https://www.reaper.fm/files/7.x/reaper${REAPER_VERSION}_linux_x86_64.tar.xz" "$TMP_TAR" "$REAPER_SHA256"
  tar -xf "$TMP_TAR" -C "$REAPER_HOME"
  rm -f "$TMP_TAR"
fi

# js_ReaScriptAPI (Media Explorer / window helpers used by several scripts)
if [ ! -f "$JSAPI_PATH" ]; then
  echo "[setup] downloading reaper_js_ReaScriptAPI64.so v${JSAPI_VERSION}"
  fetch "https://raw.githubusercontent.com/juliansader/ReaExtensions/master/js_ReaScriptAPI/v${JSAPI_VERSION}/reaper_js_ReaScriptAPI64.so" "$JSAPI_PATH" "$JSAPI_SHA256"
fi

# ReaImGui (only ReaImGui ReaScripts need it)
if [ "$MINIMAL" != "1" ] && [ ! -f "$IMGUI_PATH" ]; then
  echo "[setup] downloading reaper_imgui-x86_64.so v${IMGUI_VERSION}"
  fetch "https://github.com/cfillion/reaimgui/releases/download/v${IMGUI_VERSION}/reaper_imgui-x86_64.so" "$IMGUI_PATH" "$IMGUI_SHA256"
fi

# Install Bundler gems for reapack-index --check
if [ "$MINIMAL" != "1" ] && [ -f "$REPO_ROOT/Gemfile" ] && command -v bundle >/dev/null 2>&1; then
  (
    cd "$REPO_ROOT"
    BUNDLE_PATH="$REPO_ROOT/vendor/bundle" bundle check >/dev/null 2>&1 || \
      BUNDLE_PATH="$REPO_ROOT/vendor/bundle" bundle install --jobs 2
  )
fi

# Link convenient CLI entrypoints onto PATH
chmod +x \
  "$REPO_ROOT/Effects/LFO Maker/dev/sandbox.py" \
  "$REPO_ROOT/Effects/LFO Maker/dev/sync_gen.py" \
  "$REPO_ROOT/.agents/reaper-check.sh"
ln -sfn "$REPO_ROOT/Effects/LFO Maker/dev/sandbox.py" "$HOME/.local/bin/reaper-sandbox"
ln -sfn "$REPO_ROOT/Effects/LFO Maker/dev/sync_gen.py" "$HOME/.local/bin/sync-lfo-gen"
ln -sfn "$REPO_ROOT/.agents/reaper-check.sh" "$HOME/.local/bin/reaper-check"
# C++ extensions CLI: only a link; it fetches its SDK/compilers on first use.
[ -f "$REPO_ROOT/Extensions/ext" ] && ln -sfn "$REPO_ROOT/Extensions/ext" "$HOME/.local/bin/reaper-ext"

# Install repo-local AI skills into ~/.agents/skills for cloud agent discovery
if [ -d "$REPO_ROOT/.agents/skills" ]; then
  mkdir -p "$HOME/.agents/skills"
  for skill_dir in "$REPO_ROOT/.agents/skills"/*; do
    if [ -d "$skill_dir" ]; then
      ln -sfn "$skill_dir" "$HOME/.agents/skills/$(basename "$skill_dir")"
    fi
  done
fi

echo "[setup] cloud REAPER environment ready."
echo "  - Fast check:      reaper-check"
echo "  - ReaScript test:  reaper-sandbox --reascript ReaScripts/<file>.lua --shot gui"
echo "  - JSFX test:       reaper-sandbox --jsfx Effects/<path>.jsfx --shot ui"
echo "  - LFO Maker suite: reaper-sandbox --tests t_basic,t_timing --jobs 2"
echo "  - LFO generator:   sync-lfo-gen"
