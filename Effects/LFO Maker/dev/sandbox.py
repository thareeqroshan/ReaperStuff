#!/usr/bin/env python3
"""Headless Linux REAPER sandbox runner for ReaScripts and JSFX (including LFO Maker).

Spins up an isolated portable Linux REAPER instance inside its own Xvfb + openbox
display with Dummy Audio, installs this repository's JSFX/ReaScripts, and runs either:
  - LFO Maker sandbox tests (--tests t_basic,t_timing ... or --all)
  - Any arbitrary Lua test script (--script path/to/test.lua)
Supports parallel sharding (--jobs N) across independent Xvfb displays.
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
DEFAULT_JSAPI_PATH = Path.home() / ".local/share/reaper-cloud/UserPlugins/reaper_js_ReaScriptAPI64.so"
DEFAULT_LICENSE_PATH = Path.home() / ".local/share/reaper-cloud/reaper-license.rk"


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


def run_single_sandbox(
    *,
    repo_root: Path,
    tests: list[str],
    script_path: Path | None,
    reaper_dir: Path,
    jsapi_path: Path,
    license_path: Path | None,
    block_size: int,
    sample_rate: int,
    timeout_sec: int,
    shots_dir: Path | None,
    keep: bool,
    extra_env: dict[str, str],
    tag: str = "sandbox",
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

        if jsapi_path.exists():
            shutil.copy2(jsapi_path, app / "UserPlugins" / jsapi_path.name)
        if license_path and license_path.exists():
            shutil.copy2(license_path, app / "reaper-license.rk")

        # Install LFO Maker package & tests if present
        lfo_pkg = repo_root / "Effects" / "LFO Maker"
        if (lfo_pkg / "lfo_maker.jsfx").exists():
            shutil.copy2(lfo_pkg / "lfo_maker.jsfx", fx_dir / "lfo_maker.jsfx")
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

        # Expose repository ReaScripts inside the sandbox Scripts/ tree for general ReaScript tests
        repo_scripts_link = app / "Scripts" / "ReaperStuff"
        if (repo_root / "ReaScripts").exists() and not repo_scripts_link.exists():
            repo_scripts_link.symlink_to(repo_root / "ReaScripts")

        if script_path is not None:
            startup_code = f'dofile([==[{script_path.resolve()}]==])\n'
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

        xvfb_proc, display = start_xvfb()
        env = os.environ.copy()
        env.update(
            {
                "DISPLAY": display,
                "HOME": str(root / "home"),
                "XDG_CONFIG_HOME": str(root / "home" / ".config"),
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

        label = ", ".join(tests) if tests else str(script_path)
        print(f"[{tag}] REAPER pid {reaper_proc.pid} on {display} ({label})", flush=True)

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
                if re.search(r"REAPER v\d|unsaved project|^JS:|^FX:|^VST|^Actions$|^Scanning ", title):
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
                title_pat = lines[1] if len(lines) > 1 else ""
                match_wid = None
                for wid, pid, title in wins:
                    if pid == reaper_proc.pid and title_pat.lower() in title.lower():
                        match_wid = wid
                        break
                if match_wid:
                    msg = capture_window(env, match_wid, out / f"{name}.png")
                else:
                    msg = "no window"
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


def main() -> int:
    parser = argparse.ArgumentParser(description="Headless Linux REAPER sandbox runner")
    parser.add_argument("--tests", "-t", default="", help="Comma-separated LFO Maker test names (e.g. t_basic,t_timing)")
    parser.add_argument("--all", action="store_true", help="Run all LFO Maker tests in Effects/LFO Maker/dev/tests")
    parser.add_argument("--script", "-s", default="", help="Run a custom Lua script inside REAPER (writes result.json to REAPER_SANDBOX_OUT)")
    parser.add_argument("--jobs", "-j", type=int, default=1, help="Parallel REAPER sandbox shards (recommended <= 2 on 2-vCPU VM)")
    parser.add_argument("--block-size", type=int, default=1024)
    parser.add_argument("--srate", type=int, default=44100)
    parser.add_argument("--timeout", type=int, default=0, help="Per-shard timeout in seconds (default: 100 * tests + 60)")
    parser.add_argument("--shots-dir", default="", help="Directory to save PNG screenshots")
    parser.add_argument("--reaper-dir", default=str(DEFAULT_REAPER_DIR))
    parser.add_argument("--jsapi", default=str(DEFAULT_JSAPI_PATH))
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
    jsapi_path = Path(args.jsapi)
    license_path = Path(args.license) if args.license else None

    if args.script:
        script_path = Path(args.script)
        timeout = args.timeout if args.timeout > 0 else 120
        out = run_single_sandbox(
            repo_root=repo_root,
            tests=[],
            script_path=script_path,
            reaper_dir=reaper_dir,
            jsapi_path=jsapi_path,
            license_path=license_path,
            block_size=args.block_size,
            sample_rate=args.srate,
            timeout_sec=timeout,
            shots_dir=shots_dir,
            keep=args.keep,
            extra_env=extra_env,
            tag="script",
        )
        print(f"[script] status: {out['status']}")
        checks = out["result"].get("checks", [])
        for c in checks:
            mark = "PASS" if c.get("ok") else "FAIL"
            det = f"  -- {c['detail']}" if c.get("detail") else ""
            print(f"  {mark} {c.get('name')}{det}")
        for line in out["result"].get("log", []):
            print(f"  [log] {line}")
        fails = sum(1 for c in checks if not c.get("ok"))
        return 0 if out["status"] == "done" and fails == 0 else 1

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
                script_path=None,
                reaper_dir=reaper_dir,
                jsapi_path=jsapi_path,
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
                        script_path=None,
                        reaper_dir=reaper_dir,
                        jsapi_path=jsapi_path,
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
