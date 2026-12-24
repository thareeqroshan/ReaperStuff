#!/usr/bin/env python3
"""Headless Linux REAPER sandbox runner for ReaScripts and JSFX.

Spins up an isolated portable Linux REAPER instance inside its own Xvfb + openbox
display with Dummy Audio, loads cached UserPlugins (js_ReaScriptAPI, ReaImGui),
installs this repository's JSFX/ReaScripts, and runs one of four modes:
  - LFO Maker suite:   reaper-sandbox --tests t_basic,t_timing --jobs 2
  - Any JSFX check:    reaper-sandbox --jsfx Effects/.../my.jsfx --shot my_ui
  - Any ReaScript:     reaper-sandbox --reascript ReaScripts/my.lua --shot my_gui
  - Custom harness:    reaper-sandbox --script path/to/harness.lua
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

DEFAULT_REAPER_DIR = Path.home() / ".local/share/reaper-cloud/reaper_linux_x86_64/REAPER"
DEFAULT_PLUGINS_DIR = Path.home() / ".local/share/reaper-cloud/UserPlugins"
DEFAULT_LICENSE_PATH = Path.home() / ".local/share/reaper-cloud/reaper-license.rk"

JSON_LUA_HELPER = r"""
local function _enc(v)
  local t = type(v)
  if t == "table" then
    if #v > 0 or next(v) == nil then
      local p = {} for i, x in ipairs(v) do p[i] = _enc(x) end
      return "[" .. table.concat(p, ",") .. "]"
    end
    local p = {}
    for k, x in pairs(v) do p[#p + 1] = _enc(tostring(k)) .. ":" .. _enc(x) end
    return "{" .. table.concat(p, ",") .. "}"
  elseif t == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
  elseif t == "boolean" then return tostring(v)
  elseif t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or string.format("%.10g", v)
  end
  return "null"
end
"""


def find_repo_root(start: Path) -> Path:
    cur = start.resolve()
    for p in [cur, *cur.parents]:
        if (p / "Effects" / "LFO Maker" / "dev" / "runner.lua").exists():
            return p
    return cur


def make_runner_cross_platform(src_text: str) -> str:
    """Adapt Windows-only backslash paths in runner.lua or test files for POSIX."""
    if os.sep == "\\":
        return src_text
    text = src_text
    text = text.replace(
        '.. "\\\\Scripts\\\\tRoshan Scripts\\\\Effects\\\\LFO Maker\\\\',
        '.. "/Scripts/tRoshan Scripts/Effects/LFO Maker/',
    )
    text = text.replace('.. "\\\\Scripts\\\\__startup.lua"', '.. "/Scripts/__startup.lua"')
    text = text.replace('OUT .. "\\\\', 'OUT .. "/')
    text = text.replace('TDIR .. "\\\\', 'TDIR .. "/')
    text = text.replace('os.getenv("LFO_TDIR") .. "\\\\', 'os.getenv("LFO_TDIR") .. "/')
    text = text.replace(
        '.. "\\\\Data\\\\LFO Maker\\\\envelope presets.txt"',
        '.. "/Data/LFO Maker/envelope presets.txt"',
    )
    text = text.replace(
        '.. "\\\\Effects\\\\" .. T.JSFX_DIR:gsub("/", "\\\\") .. "\\\\lfo_maker.jsfx"',
        '.. "/Effects/" .. T.JSFX_DIR .. "/lfo_maker.jsfx"',
    )
    text = text.replace('T.SERVICE:match("^(.*\\\\)")', 'T.SERVICE:match("^(.*[/\\\\])")')
    text = text.replace('"Functions\\\\LFO Maker autostart.lua"', '"Functions/LFO Maker autostart.lua"')
    return text


def list_windows(env: dict[str, str]) -> list[tuple[str, int, str]]:
    """Return list of (hex_wid, pid, title) for windows on DISPLAY."""
    try:
        res = subprocess.run(
            ["wmctrl", "-lp"],
            env=env,
            capture_output=True,
            text=True,
            timeout=2,
        )
    except Exception:
        return []
    wins: list[tuple[str, int, str]] = []
    for line in res.stdout.splitlines():
        parts = line.split(None, 4)
        if len(parts) >= 5:
            wid, _desk, pid_s, _host, title = parts
            try:
                wins.append((wid, int(pid_s), title))
            except ValueError:
                pass
    return wins


def xdotool(env: dict[str, str], *args: str) -> None:
    try:
        subprocess.run(
            ["xdotool", *args],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=3,
        )
    except Exception:
        pass


def capture_window(env: dict[str, str], wid: str, out_png: Path) -> str:
    try:
        res = subprocess.run(
            ["import", "-window", wid, str(out_png)],
            env=env,
            capture_output=True,
            text=True,
            timeout=5,
        )
        if res.returncode == 0 and out_png.exists():
            ident = subprocess.run(
                ["identify", "-format", "%wx%h", str(out_png)],
                capture_output=True,
                text=True,
                timeout=3,
            )
            dims = ident.stdout.strip() or "ok"
            return f"ok {dims}"
        return f"import failed: {res.stderr.strip()}"
    except Exception as exc:
        return f"error: {exc}"


def start_xvfb(screen: str = "1280x900x24") -> tuple[subprocess.Popen, str]:
    r_fd, w_fd = os.pipe()
    proc = subprocess.Popen(
        ["Xvfb", "-displayfd", str(w_fd), "-screen", "0", screen, "-nolisten", "tcp"],
        pass_fds=(w_fd,),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    os.close(w_fd)
    data = b""
    deadline = time.monotonic() + 5.0
    while time.monotonic() < deadline and b"\n" not in data:
        chunk = os.read(r_fd, 64)
        if not chunk:
            break
        data += chunk
    os.close(r_fd)
    disp = data.decode().strip()
    if not disp:
        proc.kill()
        raise RuntimeError("Xvfb failed to report display number")
    return proc, f":{disp}"


def jsfx_gfx_width(path: Path) -> int:
    """Width requested by the JSFX's `@gfx W H` line (0 if none)."""
    try:
        m = re.search(r"^@gfx\s+(\d+)", path.read_text(encoding="utf-8", errors="replace"), re.M)
    except OSError:
        return 0
    return int(m.group(1)) if m else 0


def make_contact_sheet(pngs: list[Path], dest: Path, cols: int = 3, width: int = 490) -> str:
    """Tile screenshots (half size, labelled) into one PNG: one image to review instead of many."""
    if not pngs or shutil.which("montage") is None:
        return "skipped (no shots or ImageMagick montage missing)"
    res = subprocess.run(
        ["montage", "-label", "%t", "-font", "DejaVu-Sans", "-pointsize", "13", "-fill", "#dddddd",
         "-background", "#16181c", "-geometry", f"{width}x+6+6", "-tile", f"{cols}x",
         *[str(p) for p in pngs], str(dest)],
        capture_output=True, text=True, timeout=60,
    )
    return "ok" if res.returncode == 0 else f"failed: {res.stderr.strip()[:200]}"


def build_jsfx_runner_lua(
    *,
    jsfx_rel: str,
    params: list[tuple[int, float]],
    duration: float,
    shot_name: str,
    eval_lua: Path | None,
    gfx_w: int = 0,
) -> str:
    param_lines = "\n".join(f"  reaper.TrackFX_SetParam(tr, fx, {idx}, {val})" for idx, val in params)
    eval_block = ""
    if eval_lua is not None:
        eval_block = f"""
  local _efn, _eerr = loadfile([==[{eval_lua.resolve()}]==])
  if not _efn then
    check("eval script loaded", false, tostring(_eerr))
  else
    local _ok, _rerr = xpcall(function() _efn(T) end, debug.traceback)
    check("eval script ran without error", _ok, _ok and "" or tostring(_rerr))
  end
"""
    shot_block = ""
    if shot_name:
        shot_block = f"""
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(0.9)
  local ack = shot({json.dumps(shot_name)}, "*")
  check("JSFX UI screenshot captured", ack:find("^ok ") ~= nil, ack)
  local _sw = tonumber(ack:match("^ok (%d+)x")) or 0
  if {gfx_w} > 0 then
    -- A JSFX that fails to compile still loads and exposes its sliders, but its window only
    -- shows the error text at a small default size, so a narrow shot means a compile error.
    check("JSFX compiled (UI rendered at its @gfx width)", _sw >= {gfx_w} - 2,
      _sw >= {gfx_w} - 2 and ack or ("window is " .. _sw .. " px wide, @gfx asks for {gfx_w}: open the shot to read the error"))
  end
"""
    return f"""-- Auto-generated generic JSFX smoke/iteration harness
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local checks, logs = {{}}, {{}}
local function log(...) local t = {{}} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end logs[#logs + 1] = table.concat(t, " ") end
local function check(name, ok, detail) checks[#checks + 1] = {{ name = name, ok = not not ok, detail = detail ~= nil and tostring(detail) or "" }} return ok end
local function sleep(s) local t = reaper.time_precise() + s; repeat coroutine.yield() until reaper.time_precise() >= t end
local function wait(fn, timeout) local t = reaper.time_precise() + (timeout or 5); repeat if fn() then return true end coroutine.yield() until reaper.time_precise() >= t; return false end
local shotn = 0
local function shot(name, title)
  shotn = shotn + 1
  local req = OUT .. "/shotreq_" .. shotn .. ".txt"
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\\n" .. (title or "*") .. "\\n"); f:close(); os.rename(req .. ".tmp", req)
  local ack = OUT .. "/shotack_" .. shotn .. ".txt"
  wait(function() return reaper.file_exists(ack) end, 10)
  local a = io.open(ack); local s = a and a:read("l") or "no ack"; if a then a:close() end
  log("shot", name, s)
  return s
end
{JSON_LUA_HELPER}
local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write(_enc({{ checks = checks, log = logs }}))
  f:close()
  os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  log("reaper", reaper.GetAppVersion(), "audio", reaper.Audio_IsRunning(), "js_api", reaper.JS_Window_Find ~= nil, "imgui", reaper.ImGui_CreateContext ~= nil)
  reaper.InsertTrackAtIndex(0, true)
  local tr = reaper.GetTrack(0, 0)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "jsfx_test", true)
  local fx = reaper.TrackFX_AddByName(tr, "JS:" .. {json.dumps(jsfx_rel)}, false, -1)
  check("JSFX loaded", fx >= 0, {json.dumps(jsfx_rel)})
  if fx < 0 then return end
  local np = reaper.TrackFX_GetNumParams(tr, fx)
  local _, fxname = reaper.TrackFX_GetFXName(tr, fx)
  check("JSFX compiled with parameters", np >= 3, string.format("%s (%d params)", tostring(fxname), np))
{param_lines}
  sleep({duration})
  local sample_count = math.min(np, 12)
  local vals = {{}}
  for p = 0, sample_count - 1 do
    local v = reaper.TrackFX_GetParam(tr, fx, p)
    local _, pn = reaper.TrackFX_GetParamName(tr, fx, p)
    vals[#vals + 1] = string.format("%d:%s=%.4g", p, tostring(pn), v)
  end
  log("params:", table.concat(vals, ", "))
  local T = {{ tr = tr, fx = fx, np = np, check = check, log = log, sleep = sleep, wait = wait, shot = shot }}
{eval_block}
{shot_block}
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then check("runner", false, err .. "\\n" .. debug.traceback(co)); finish(); return end
  if coroutine.status(co) == "dead" then finish(); return end
  reaper.defer(step)
end
reaper.defer(step)
"""


def build_reascript_runner_lua(
    *,
    script_path: Path,
    setup_path: Path | None,
    wait_sec: float,
    shot_name: str,
    shot_title: str,
) -> str:
    setup_block = ""
    if setup_path is not None:
        setup_block = f"""
  local _sfn, _serr = loadfile([==[{setup_path.resolve()}]==])
  if not _sfn then
    check("setup script loaded", false, tostring(_serr))
    return
  end
  local _sok, _srunerr = xpcall(_sfn, debug.traceback)
  check("setup script ran cleanly", _sok, _sok and "" or tostring(_srunerr))
  if not _sok then return end
"""
    shot_block = ""
    if shot_name:
        shot_block = f"""
  local ack = shot({json.dumps(shot_name)}, {json.dumps(shot_title or "*")})
  check("ReaScript window screenshot captured", ack:find("^ok ") ~= nil, ack)
"""
    return f"""-- Auto-generated generic ReaScript + ReaImGui runner
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local checks, logs = {{}}, {{}}
local function log(...) local t = {{}} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end logs[#logs + 1] = table.concat(t, " ") end
local function check(name, ok, detail) checks[#checks + 1] = {{ name = name, ok = not not ok, detail = detail ~= nil and tostring(detail) or "" }} return ok end
local function sleep(s) local t = reaper.time_precise() + s; repeat coroutine.yield() until reaper.time_precise() >= t end
local function wait(fn, timeout) local t = reaper.time_precise() + (timeout or 5); repeat if fn() then return true end coroutine.yield() until reaper.time_precise() >= t; return false end
local shotn = 0
local function shot(name, title)
  shotn = shotn + 1
  local req = OUT .. "/shotreq_" .. shotn .. ".txt"
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\\n" .. (title or "*") .. "\\n"); f:close(); os.rename(req .. ".tmp", req)
  local ack = OUT .. "/shotack_" .. shotn .. ".txt"
  wait(function() return reaper.file_exists(ack) end, 10)
  local a = io.open(ack); local s = a and a:read("l") or "no ack"; if a then a:close() end
  log("shot", name, s)
  return s
end
{JSON_LUA_HELPER}
local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write(_enc({{ checks = checks, log = logs }}))
  f:close()
  os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

-- Wrap reaper.defer so runtime errors inside deferred ReaImGui loops are caught cleanly
local _orig_defer = reaper.defer
local _defer_errors = {{}}
reaper.defer = function(fn)
  return _orig_defer(function()
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then _defer_errors[#_defer_errors + 1] = tostring(err) end
  end)
end

local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  log("reaper", reaper.GetAppVersion(), "audio", reaper.Audio_IsRunning(), "js_api", reaper.JS_Window_Find ~= nil, "imgui", reaper.ImGui_CreateContext ~= nil)
{setup_block}
  local spath = [==[{script_path.resolve()}]==]
  -- Provide script path via get_action_context fallback when loaded with dofile
  local _orig_ctx = reaper.get_action_context
  reaper.get_action_context = function()
    local is_new, fn, sec, cmd, mode, res, val, ctx = _orig_ctx()
    return is_new, spath, sec, cmd, mode, res, val, ctx
  end
  local fn, lerr = loadfile(spath)
  if not fn then
    check("ReaScript syntax valid", false, tostring(lerr))
    return
  end
  local ok, err = xpcall(fn, debug.traceback)
  check("ReaScript ran without error", ok, ok and spath or tostring(err))
  if not ok then return end
  sleep({wait_sec})
  check("No deferred runtime errors", #_defer_errors == 0, table.concat(_defer_errors, "\\n"))
{shot_block}
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then check("runner", false, err .. "\\n" .. debug.traceback(co)); finish(); return end
  if coroutine.status(co) == "dead" then finish(); return end
  _orig_defer(step)
end
_orig_defer(step)
"""


def run_single_sandbox(
    *,
    repo_root: Path,
    tests: list[str],
    startup_lua_override: str | None,
    jsfx_source: Path | None,
    reaper_dir: Path,
    plugins_dir: Path,
    license_path: Path | None,
    block_size: int,
    sample_rate: int,
    timeout_sec: int,
    shots_dir: Path | None,
    keep: bool,
    extra_env: dict[str, str],
    tag: str = "sandbox",
    label: str = "",
    sheet_name: str = "",
) -> dict:
    if not (reaper_dir / "reaper").exists():
        raise FileNotFoundError(
            f"REAPER binary not found at {reaper_dir / 'reaper'}. "
            "Run 'bash .agents/setup-cloud-reaper.sh' first."
        )

    root = Path(tempfile.mkdtemp(prefix=f"reaper-{tag}-"))
    app = root / "REAPER"
    out = root / "out"
    tdir = root / "tests"
    lfo_dev = repo_root / "Effects" / "LFO Maker" / "dev"
    fx_dir = app / "Effects" / "tRoshan Scripts" / "Effects" / "LFO Maker"
    sc_dir = app / "Scripts" / "tRoshan Scripts" / "Effects" / "LFO Maker"

    xvfb_proc = None
    wm_proc = None
    reaper_proc = None
    status = "not started"
    result_data: dict = {"checks": [], "log": []}

    try:
        for d in [
            app,
            app / "UserPlugins",
            app / "Data",
            app / "Effects" / "Probe",
            app / "Effects" / "SandboxTarget",
            fx_dir,
            sc_dir / "Functions",
            out,
            tdir,
            root / "home",
        ]:
            d.mkdir(parents=True, exist_ok=True)

        # Copy portable REAPER (the reaper binary must not be symlinked so /proc/self/exe stays inside sandbox)
        for item in reaper_dir.iterdir():
            dst = app / item.name
            if item.is_dir():
                shutil.copytree(item, dst, symlinks=True, dirs_exist_ok=True)
            else:
                shutil.copy2(item, dst)

        # Load all cached native Linux REAPER extensions (js_ReaScriptAPI, ReaImGui, etc.)
        if plugins_dir.exists():
            for so in plugins_dir.glob("*.so"):
                shutil.copy2(so, app / "UserPlugins" / so.name)
        if license_path and license_path.exists():
            shutil.copy2(license_path, app / "reaper-license.rk")

        # Install LFO Maker package & tests if present
        lfo_pkg = repo_root / "Effects" / "LFO Maker"
        if (lfo_pkg / "lfo_maker.jsfx").exists():
            shutil.copy2(lfo_pkg / "lfo_maker.jsfx", fx_dir / "lfo_maker.jsfx")
            # the Maker Kit copy it imports (ReaPack installs it next to the JSFX)
            for inc in lfo_pkg.glob("*.jsfx-inc"):
                shutil.copy2(inc, fx_dir / inc.name)
        if (lfo_dev / "fixtures" / "lfo_maker_v3.jsfx").exists():
            shutil.copy2(lfo_dev / "fixtures" / "lfo_maker_v3.jsfx", fx_dir / "lfo_maker_v3.jsfx")
        if (lfo_pkg / "tRoshan_LFO Maker - Link service.lua").exists():
            shutil.copy2(
                lfo_pkg / "tRoshan_LFO Maker - Link service.lua",
                sc_dir / "tRoshan_LFO Maker - Link service.lua",
            )
        if (lfo_pkg / "tRoshan_LFO Maker - Start link service with REAPER.lua").exists():
            shutil.copy2(
                lfo_pkg / "tRoshan_LFO Maker - Start link service with REAPER.lua",
                sc_dir / "tRoshan_LFO Maker - Start link service with REAPER.lua",
            )
        if (lfo_pkg / "Functions" / "LFO Maker autostart.lua").exists():
            shutil.copy2(
                lfo_pkg / "Functions" / "LFO Maker autostart.lua",
                sc_dir / "Functions" / "LFO Maker autostart.lua",
            )
        if (lfo_dev / "probe").exists():
            for pf in (lfo_dev / "probe").glob("*.jsfx"):
                shutil.copy2(pf, app / "Effects" / "Probe" / pf.name)

        # Install all other JSFX packages under Effects/<PackageName>/ at their ReaPack paths
        effects_root = repo_root / "Effects"
        if effects_root.exists():
            for pkg_dir in sorted(effects_root.iterdir()):
                if not pkg_dir.is_dir() or pkg_dir.name == "LFO Maker":
                    continue
                jsfx_files = list(pkg_dir.glob("*.jsfx")) + list(pkg_dir.glob("*.jsfx-inc"))
                lua_files = list(pkg_dir.glob("*.lua"))
                fn_dir = pkg_dir / "Functions"
                if not jsfx_files and not lua_files:
                    continue
                pkg_fx_dir = app / "Effects" / "tRoshan Scripts" / "Effects" / pkg_dir.name
                pkg_sc_dir = app / "Scripts" / "tRoshan Scripts" / "Effects" / pkg_dir.name
                pkg_fx_dir.mkdir(parents=True, exist_ok=True)
                for jf in jsfx_files + list(pkg_dir.glob("*.wav")):
                    shutil.copy2(jf, pkg_fx_dir / jf.name)
                if lua_files or fn_dir.exists():
                    (pkg_sc_dir / "Functions").mkdir(parents=True, exist_ok=True)
                    for lf in lua_files:
                        shutil.copy2(lf, pkg_sc_dir / lf.name)
                    if fn_dir.exists():
                        for ff in fn_dir.glob("*.lua"):
                            shutil.copy2(ff, pkg_sc_dir / "Functions" / ff.name)

        # Copy target JSFX (and any sibling .jsfx-inc files) for --jsfx mode
        if jsfx_source is not None:
            jsfx_resolved = jsfx_source.resolve()
            shutil.copy2(jsfx_resolved, app / "Effects" / "SandboxTarget" / jsfx_resolved.name)
            for inc in [*jsfx_resolved.parent.glob("*.jsfx-inc"), *jsfx_resolved.parent.glob("*.wav")]:
                shutil.copy2(inc, app / "Effects" / "SandboxTarget" / inc.name)

        # Expose repository ReaScripts inside sandbox Scripts/
        repo_scripts_link = app / "Scripts" / "ReaperStuff"
        if (repo_root / "ReaScripts").exists() and not repo_scripts_link.exists():
            repo_scripts_link.symlink_to(repo_root / "ReaScripts")

        if startup_lua_override is not None:
            (tdir / "harness.lua").write_text(startup_lua_override, encoding="utf-8")
            startup_code = f'dofile([==[{tdir / "harness.lua"}]==])\n'
        else:
            runner_src = (lfo_dev / "runner.lua").read_text(encoding="utf-8")
            (tdir / "runner.lua").write_text(make_runner_cross_platform(runner_src), encoding="utf-8")
            for tf in (lfo_dev / "tests").glob("*.lua"):
                (tdir / tf.name).write_text(
                    make_runner_cross_platform(tf.read_text(encoding="utf-8")),
                    encoding="utf-8",
                )
            startup_code = f'dofile([==[{tdir / "runner.lua"}]==])\n'

        (app / "Scripts").mkdir(parents=True, exist_ok=True)
        (app / "Scripts" / "__startup.lua").write_text(startup_code, encoding="utf-8")

        now_ts = int(time.time())
        ini_lines = [
            "[REAPER]",
            "mixwnd_vis=0",
            "wnd_x=40",
            "wnd_y=40",
            "wnd_w=1280",
            "wnd_h=820",
            "wnd_state=0",
            "vstpath=",
            "clap_path_linux=",
            "lv2path_linux=;",
            "dockheight=320",
            "verchk=0",
            "audiocloseinactive=0",
            "linux_audio_mode=2",
            f"linux_audio_srate={sample_rate}",
            f"linux_audio_bsize={block_size}",
            "[audioconfig]",
            "mode=4",
            f"dummy_srate={sample_rate}",
            f"dummy_blocksize={block_size}",
            "[verchk]",
            f"lastt={now_ts}",
            "",
        ]
        (app / "reaper.ini").write_text("\n".join(ini_lines), encoding="ascii")

        # SANDBOX_SCREEN (e.g. 2600x1400x24) gives the virtual screen room for several windows side by side (docs media)
        xvfb_proc, display = start_xvfb(os.environ.get("SANDBOX_SCREEN", "1280x900x24"))
        env = os.environ.copy()
        env.update(
            {
                "DISPLAY": display,
                "HOME": str(root / "home"),
                "XDG_CONFIG_HOME": str(root / "home" / ".config"),
                "LIBGL_ALWAYS_SOFTWARE": "1",
                "LFO_OUT": str(out),
                "LFO_TDIR": str(tdir),
                "LFO_TESTS": ",".join(tests),
                "REAPER_SANDBOX_OUT": str(out),
                "REAPER_REPO_ROOT": str(repo_root),
            }
        )
        env.update(extra_env)

        wm_proc = subprocess.Popen(
            ["openbox"],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        time.sleep(0.3)

        reaper_log = open(out / "reaper.log", "wb")
        reaper_proc = subprocess.Popen(
            [str(app / "reaper"), "-newinst", "-nosplash", "-new"],
            env=env,
            cwd=str(app),
            stdout=reaper_log,
            stderr=subprocess.STDOUT,
        )
        reaper_log.close()

        run_label = label or ", ".join(tests)
        print(f"[{tag}] REAPER pid {reaper_proc.pid} on {display} ({run_label})", flush=True)

        deadline = time.monotonic() + timeout_sec
        result_file = out / "result.json"
        seen_dialogs: set[str] = set()
        pending_dialogs: dict[str, float] = {}
        used_answers: set[int] = set()
        status = "timeout"

        while time.monotonic() < deadline:
            if reaper_proc.poll() is not None:
                status = "done" if result_file.exists() else f"REAPER exited (code {reaper_proc.returncode})"
                break
            if result_file.exists():
                status = "done"
                break

            wins = list_windows(env)
            for wid, pid, title in wins:
                if pid != reaper_proc.pid:
                    continue
                if re.search(r"REAPER v\d|unsaved project|^JS:|^FX:|^VST|^Actions$|^Scanning |^Rendering to file|^Visual Maker - ", title):
                    continue
                if wid in seen_dialogs:
                    continue

                if wid not in pending_dialogs:
                    with open(out / "dialogs.txt", "a", encoding="utf-8") as df:
                        df.write(f"{title}\t\n")

                ans_file = out / "answers.txt"
                ans_val = None
                if ans_file.exists():
                    lines = ans_file.read_text(encoding="utf-8").splitlines()
                    for idx, line in enumerate(lines):
                        if idx in used_answers or "\t" not in line:
                            continue
                        pat, val = line.split("\t", 1)
                        if pat.lower() in title.lower():
                            ans_val = val
                            used_answers.add(idx)
                            break

                is_auto = title == "Portable installation" or "audio device" in title.lower()
                is_nag = "about reaper" in title.lower() or "evaluating" in title.lower()

                if is_nag:
                    if wid not in pending_dialogs:
                        pending_dialogs[wid] = time.monotonic()
                        print(f"[{tag}] evaluation dialog '{title}', waiting 5.5s...", flush=True)
                    if time.monotonic() - pending_dialogs[wid] < 5.5:
                        continue
                    xdotool(env, "windowactivate", "--sync", wid, "key", "Return")
                    seen_dialogs.add(wid)
                    continue

                if not ans_val and not is_auto:
                    if wid not in pending_dialogs:
                        pending_dialogs[wid] = time.monotonic()
                        print(f"[{tag}] dialog '{title}'", flush=True)
                    if time.monotonic() - pending_dialogs[wid] < 8.0:
                        continue
                    print(f"[{tag}] dialog '{title}' unanswered for 8s: pressing Escape", flush=True)
                    xdotool(env, "windowactivate", "--sync", wid, "key", "Escape")
                    seen_dialogs.add(wid)
                    continue

                seen_dialogs.add(wid)
                if is_auto:
                    xdotool(env, "windowactivate", "--sync", wid, "key", "Return")
                    print(f"[{tag}] auto-answered '{title}'", flush=True)
                elif ans_val is not None:
                    if ans_val.startswith("button:"):
                        btn = ans_val[7:].strip().lower()
                        if btn in ("ok", "yes"):
                            xdotool(env, "windowactivate", "--sync", wid, "key", "Return")
                        elif btn in ("cancel", "no"):
                            xdotool(env, "windowactivate", "--sync", wid, "key", "Escape")
                        else:
                            xdotool(env, "windowactivate", "--sync", wid, "key", "Return")
                    else:
                        xdotool(
                            env,
                            "windowactivate",
                            "--sync",
                            wid,
                            "key",
                            "ctrl+a",
                            "type",
                            "--clearmodifiers",
                            "--delay",
                            "10",
                            ans_val,
                        )
                        time.sleep(0.1)
                        xdotool(env, "windowactivate", "--sync", wid, "key", "Return")
                    print(f"[{tag}] answered '{title}' with '{ans_val}'", flush=True)

            for req in sorted(out.glob("shotreq_*.txt")):
                n = req.stem.replace("shotreq_", "", 1)
                lines = req.read_text(encoding="utf-8").splitlines()
                name = lines[0] if len(lines) > 0 else f"shot_{n}"
                title_pat = lines[1] if len(lines) > 1 else "*"
                match_wid = None
                if title_pat == "*":
                    # Match the newest non-main REAPER window (FX window or ReaImGui GUI)
                    candidates = [
                        (wid, title)
                        for wid, pid, title in wins
                        if pid == reaper_proc.pid and not re.search(r"REAPER v\d|unsaved project|^Scanning ", title)
                    ]
                    if candidates:
                        match_wid = candidates[-1][0]
                else:
                    for wid, pid, title in wins:
                        if pid == reaper_proc.pid and title_pat.lower() in title.lower():
                            match_wid = wid
                            break
                if match_wid:
                    msg = capture_window(env, match_wid, out / f"{name}.png")
                else:
                    msg = f"no window (available: {[t for _, p, t in wins if p == reaper_proc.pid]})"
                req.unlink(missing_ok=True)
                (out / f"shotack_{n}.txt").write_text(msg + "\n", encoding="utf-8")

            time.sleep(0.1)

        if result_file.exists():
            result_data = json.loads(result_file.read_text(encoding="utf-8"))

        if shots_dir is not None:
            pngs = sorted(out.glob("*.png"))
            if pngs:
                shots_dir.mkdir(parents=True, exist_ok=True)
                for p in pngs:
                    shutil.copy2(p, shots_dir / p.name)
                print(f"[{tag}] screenshots copied to {shots_dir}: {', '.join(p.name for p in pngs)}", flush=True)
                if sheet_name:
                    sheet = shots_dir / f"{sheet_name}.png"
                    status = make_contact_sheet([shots_dir / p.name for p in pngs if p.stem != sheet_name], sheet)
                    print(f"[{tag}] contact sheet {sheet}: {status}", flush=True)

    finally:
        for p in (reaper_proc, wm_proc, xvfb_proc):
            if p is not None and p.poll() is None:
                p.terminate()
                try:
                    p.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    p.kill()
                    p.wait(timeout=2)
        if keep:
            print(f"[{tag}] kept sandbox at {root}", flush=True)
        else:
            shutil.rmtree(root, ignore_errors=True)

    return {"tag": tag, "status": status, "result": result_data}


def print_single_output(out: dict) -> int:
    print(f"\n[{out['tag']}] status: {out['status']}")
    checks = out["result"].get("checks", [])
    passed = 0
    failed = 0
    for c in checks:
        ok = bool(c.get("ok"))
        passed += int(ok)
        failed += int(not ok)
        det = f"  -- {c['detail']}" if c.get("detail") else ""
        print(f"  {'PASS' if ok else 'FAIL'} {c.get('name')}{det}")
    for line in out["result"].get("log", []):
        print(f"  [log] {line}")
    print(f"\n[summary] {passed} passed, {failed} failed")
    return 0 if out["status"] == "done" and failed == 0 else 1


def main() -> int:
    parser = argparse.ArgumentParser(description="Headless Linux REAPER sandbox runner for ReaScripts and JSFX")
    parser.add_argument("--tests", "-t", default="", help="Comma-separated LFO Maker test names (e.g. t_basic,t_timing)")
    parser.add_argument("--all", action="store_true", help="Run all LFO Maker tests in Effects/LFO Maker/dev/tests")
    parser.add_argument("--jsfx", default="", help="Compile and smoke-test any .jsfx file inside REAPER")
    parser.add_argument("--param", action="append", default=[], help="For --jsfx: set parameter IDX=VALUE (repeatable)")
    parser.add_argument("--duration", type=float, default=0.8, help="For --jsfx: audio run time in seconds before sampling")
    parser.add_argument("--eval-lua", default="", help="For --jsfx: optional Lua file returning function(T) for extra assertions")
    parser.add_argument("--reascript", default="", help="Run any .lua ReaScript (including ReaImGui GUIs) inside REAPER")
    parser.add_argument("--setup", default="", help="For --reascript: optional Lua setup file run before the ReaScript")
    parser.add_argument("--wait", type=float, default=1.2, help="For --reascript: seconds to let defer/GUI loops run")
    parser.add_argument("--shot", default="", help="For --jsfx/--reascript: capture a PNG screenshot with this basename")
    parser.add_argument("--sheet", default="", help="Also tile every screenshot of the run into one labelled PNG with this basename (cheaper to review)")
    parser.add_argument("--shot-title", default="*", help="For --reascript: window title substring to capture (default: newest non-main window)")
    parser.add_argument("--script", "-s", default="", help="Run a raw custom Lua harness script as __startup.lua")
    parser.add_argument("--jobs", "-j", type=int, default=1, help="Parallel REAPER sandbox shards (recommended <= 2 on 2-vCPU VM)")
    parser.add_argument("--block-size", type=int, default=1024)
    parser.add_argument("--srate", type=int, default=44100)
    parser.add_argument("--timeout", type=int, default=0, help="Per-shard timeout in seconds")
    parser.add_argument("--shots-dir", default="", help="Directory to save PNG screenshots")
    parser.add_argument("--reaper-dir", default=str(DEFAULT_REAPER_DIR))
    parser.add_argument("--plugins-dir", default=str(DEFAULT_PLUGINS_DIR))
    parser.add_argument("--license", default=str(DEFAULT_LICENSE_PATH))
    parser.add_argument("--keep", action="store_true", help="Keep temporary sandbox folder after run")
    parser.add_argument("--env", action="append", default=[], help="Extra KEY=VALUE env var for REAPER")
    args = parser.parse_args()

    repo_root = find_repo_root(Path.cwd())
    lfo_dev = repo_root / "Effects" / "LFO Maker" / "dev"
    shots_dir = Path(args.shots_dir) if args.shots_dir else (lfo_dev / "shots")
    extra_env = {}
    for item in args.env:
        if "=" in item:
            k, v = item.split("=", 1)
            extra_env[k] = v

    reaper_dir = Path(args.reaper_dir)
    plugins_dir = Path(args.plugins_dir)
    license_path = Path(args.license) if args.license else None

    # Mode 1: Generic JSFX test
    if args.jsfx:
        jsfx_path = Path(args.jsfx)
        if not jsfx_path.exists():
            print(f"error: JSFX file not found: {jsfx_path}", file=sys.stderr)
            return 1
        params: list[tuple[int, float]] = []
        for p in args.param:
            if "=" not in p:
                print(f"error: --param must be IDX=VALUE, got {p!r}", file=sys.stderr)
                return 1
            k, v = p.split("=", 1)
            params.append((int(k), float(v)))
        eval_path = Path(args.eval_lua) if args.eval_lua else None
        lua_code = build_jsfx_runner_lua(
            jsfx_rel=f"SandboxTarget/{jsfx_path.name}",
            params=params,
            duration=args.duration,
            shot_name=args.shot,
            eval_lua=eval_path,
            gfx_w=jsfx_gfx_width(jsfx_path),
        )
        out = run_single_sandbox(
            repo_root=repo_root,
            tests=[],
            startup_lua_override=lua_code,
            jsfx_source=jsfx_path,
            reaper_dir=reaper_dir,
            plugins_dir=plugins_dir,
            license_path=license_path,
            block_size=args.block_size,
            sample_rate=args.srate,
            timeout_sec=args.timeout if args.timeout > 0 else 90,
            shots_dir=shots_dir, sheet_name=args.sheet,
            keep=args.keep,
            extra_env=extra_env,
            tag="jsfx",
            label=str(jsfx_path),
        )
        return print_single_output(out)

    # Mode 2: Generic ReaScript / ReaImGui test
    if args.reascript:
        script_path = Path(args.reascript)
        if not script_path.exists():
            print(f"error: ReaScript file not found: {script_path}", file=sys.stderr)
            return 1
        setup_path = Path(args.setup) if args.setup else None
        lua_code = build_reascript_runner_lua(
            script_path=script_path,
            setup_path=setup_path,
            wait_sec=args.wait,
            shot_name=args.shot,
            shot_title=args.shot_title,
        )
        out = run_single_sandbox(
            repo_root=repo_root,
            tests=[],
            startup_lua_override=lua_code,
            jsfx_source=None,
            reaper_dir=reaper_dir,
            plugins_dir=plugins_dir,
            license_path=license_path,
            block_size=args.block_size,
            sample_rate=args.srate,
            timeout_sec=args.timeout if args.timeout > 0 else 90,
            shots_dir=shots_dir, sheet_name=args.sheet,
            keep=args.keep,
            extra_env=extra_env,
            tag="reascript",
            label=str(script_path),
        )
        return print_single_output(out)

    # Mode 3: Raw custom harness script
    if args.script:
        script_path = Path(args.script)
        if not script_path.exists():
            print(f"error: script file not found: {script_path}", file=sys.stderr)
            return 1
        out = run_single_sandbox(
            repo_root=repo_root,
            tests=[],
            startup_lua_override=f'dofile([==[{script_path.resolve()}]==])\n',
            jsfx_source=None,
            reaper_dir=reaper_dir,
            plugins_dir=plugins_dir,
            license_path=license_path,
            block_size=args.block_size,
            sample_rate=args.srate,
            timeout_sec=args.timeout if args.timeout > 0 else 120,
            shots_dir=shots_dir, sheet_name=args.sheet,
            keep=args.keep,
            extra_env=extra_env,
            tag="script",
            label=str(script_path),
        )
        return print_single_output(out)

    # Mode 4: LFO Maker sandbox suite
    if args.tests:
        tests = [t.strip().removesuffix(".lua") for t in args.tests.split(",") if t.strip()]
    elif args.all:
        tests = sorted(p.stem for p in (lfo_dev / "tests").glob("t_*.lua"))
    else:
        tests = ["t_basic"]

    jobs = max(1, min(args.jobs, len(tests)))
    shards: list[list[str]] = [[] for _ in range(jobs)]
    for idx, t in enumerate(tests):
        shards[idx % jobs].append(t)

    outputs = []
    if jobs == 1:
        timeout = args.timeout if args.timeout > 0 else (100 * len(shards[0]) + 60)
        outputs.append(
            run_single_sandbox(
                repo_root=repo_root,
                tests=shards[0],
                startup_lua_override=None,
                jsfx_source=None,
                reaper_dir=reaper_dir,
                plugins_dir=plugins_dir,
                license_path=license_path,
                block_size=args.block_size,
                sample_rate=args.srate,
                timeout_sec=timeout,
                shots_dir=shots_dir,
                keep=args.keep,
                extra_env=extra_env,
                tag="shard-1",
            )
        )
    else:
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            futs = []
            for i, shard in enumerate(shards, 1):
                timeout = args.timeout if args.timeout > 0 else (100 * len(shard) + 60)
                futs.append(
                    pool.submit(
                        run_single_sandbox,
                        repo_root=repo_root,
                        tests=shard,
                        startup_lua_override=None,
                        jsfx_source=None,
                        reaper_dir=reaper_dir,
                        plugins_dir=plugins_dir,
                        license_path=license_path,
                        block_size=args.block_size,
                        sample_rate=args.srate,
                        timeout_sec=timeout,
                        shots_dir=shots_dir,
                        keep=args.keep,
                        extra_env=extra_env,
                        tag=f"shard-{i}",
                    )
                )
            for f in as_completed(futs):
                outputs.append(f.result())
        outputs.sort(key=lambda x: x["tag"])

    total_passed = 0
    total_failed = 0
    all_done = True
    for out in outputs:
        print(f"\n[{out['tag']}] status: {out['status']}")
        if out["status"] != "done":
            all_done = False
        checks = out["result"].get("checks", [])
        for c in checks:
            ok = bool(c.get("ok"))
            total_passed += int(ok)
            total_failed += int(not ok)
            det = f"  -- {c['detail']}" if c.get("detail") else ""
            print(f"  {'PASS' if ok else 'FAIL'} {c.get('name')}{det}")
        for line in out["result"].get("log", []):
            print(f"  [log] {line}")

    print(f"\n[summary] {total_passed} passed, {total_failed} failed ({len(tests)} test(s) across {jobs} shard(s))")
    return 0 if all_done and total_failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
