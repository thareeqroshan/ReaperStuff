# AI Agent Guide — thareeqroshan/ReaperStuff

This repository contains REAPER 7 ReaScripts (`ReaScripts/`) and JSFX plugins (`Effects/`), distributed via ReaPack, plus native C++ extensions (`Extensions/`). Skip `Extensions/` unless the task is C++: read `Extensions/README.md` first, then use `reaper-ext test <name>` (toolchain is fetched on first use).

## Git & GitHub Policy (Required)
- **Author identity:** Always commit as `thareeqroshan <thareeqroshan@gmail.com>` via the connected GitHub account (`gh`). Never use any other email or `noreply` address.
- **Branching & releases:** Work on feature branches, open a PR into `master`, and wait for checks before merging.
- **Never edit `index.xml` manually:** `.github/workflows/deploy.yml` regenerates `index.xml` automatically on `master` after merge.
- **Never commit REAPER licenses (`reaper-license.rk`), screenshots (`shots/`), or `vendor/bundle/`.**

## Fast Cloud Iteration Workflow

The cloud environment (`.agents/environment.json` -> `.agents/setup-cloud-reaper.sh`) pre-installs:
- `lua5.4` / `luac5.4` and Bundler (`reapack-index`)
- Portable Linux x86_64 **REAPER 7** (`~/.local/share/reaper-cloud/reaper_linux_x86_64/REAPER`)
- Native Linux extensions in `~/.local/share/reaper-cloud/UserPlugins/`:
  - `reaper_js_ReaScriptAPI64.so`
  - `reaper_imgui-x86_64.so` (renders via Mesa software OpenGL under `Xvfb`)
- CLI commands on `PATH`: `reaper-check`, `reaper-sandbox`, `sync-lfo-gen`, `reaper-ext` (C++ only)

### Tier 1 — Instant checks (<2s, run before every commit)
```bash
reaper-check            # --verbose also lists every passing regression test
```
Runs (the regression step prints only FAIL lines and the summary):
1. `luac5.4 -p` syntax check on all `.lua` files in `ReaScripts/`, `Effects/`, and `tests/`
2. `sync-lfo-gen --check` (ensures LFO Maker's `u_` UI generator matches `a_`)
3. `lua5.4 tests/reascript_regressions.lua` (mocked Lua 5.4 regression suite)
4. `bash .agents/sync-maker-kit.sh --check` (every plugin's Maker Kit copy matches `Effects/Maker Kit/`)
5. `BUNDLE_PATH=vendor/bundle bundle exec reapack-index --check` (ReaPack package header validation)

### Tier 2 — Fast headless REAPER iteration (5–10s per run)
Run **any ReaScript** (including ReaImGui GUIs) in a real headless REAPER instance and capture a screenshot:
```bash
reaper-sandbox --reascript ReaScripts/tRoshan_Create_Regions_From_Selected_Items.lua \
  --setup /tmp/setup.lua --shot regions_ui --wait 1.5
```
Run **any JSFX** in a real headless REAPER instance with Dummy Audio (44.1 kHz / 1024 blocks), verify compilation & parameters, and capture its `@gfx` UI:
```bash
reaper-sandbox --jsfx "Effects/LFO Maker/lfo_maker.jsfx" --param 8=0 --shot lfo_ui
```
Screenshots are copied to `Effects/LFO Maker/dev/shots/` (git-ignored) unless `--shots-dir` is passed. Inspect them directly to verify `@gfx` or ReaImGui layout visually before finishing UI work.
- Output: failed checks, log lines (in suite runs only those of failed tests, with each check's test named) and a `[summary]` line; add `--verbose` for every check. A suite run that fails ends with a `[rerun] reaper-sandbox --tests …` line.
- A run that doesn't finish (timeout, `--stall`, REAPER exiting) still reports the checks that finished and names the test that was running, prints the tail of `reaper.log` and `dialogs.txt`, and keeps its sandbox folder (path printed; delete it when done) instead of making you rerun with `--keep`.
- Add `--sheet sheet` to tile every shot of a run into one labelled half-size PNG: review that one image instead of opening each shot (much cheaper in tokens).
- `--jsfx` fails the run if the window is narrower than the JSFX's `@gfx` width. A JSFX with a compile error still loads and exposes its sliders, but its window only shows the error text.
- Scripted UI states: `Effects/Phase Sampler/dev/ui_shots.lua` loads generated samples through the real loader scripts and runs a scenario file (`--env PS_SCEN=/abs/path.lua`). It can set params, click and drag through the gmem mouse hook, and take shots. Copy that pattern for other JSFX.
- UI regression: `Effects/Modal Forge/dev/ui_test.lua` clicks through a Maker Kit `@gfx` (mouse hook in logical px, screenshot y − 29), reads telemetry the plugin writes to `gmem[40..45]`, reports pass/fail checks plus a frame-time budget, and takes shots. Copy it when porting another plugin to the kit.

### Cloud environment notes
- Network: the environment must allow `www.reaper.fm` **and** `dlcf.reaper.fm` (the tarball redirects there), plus `raw.githubusercontent.com`, `github.com`, and `release-assets.githubusercontent.com` for the extensions.
- REAPER and the extensions are pinned and SHA-256 checked in `setup-cloud-reaper.sh`. Bump `REAPER_VERSION` and `REAPER_SHA256` together.
- `REAPER_SETUP_MINIMAL=1 bash .agents/setup-cloud-reaper.sh` installs only what headless JSFX/ReaScript runs need: no Ruby/ReaPack tooling and no ReaImGui. Use the full setup before `reaper-check`.
- EEL2 gotchas the sandbox catches: names are case-insensitive (`UN_PEND` is `un_pend`), functions must be defined before their first caller, and `while (c) x += 1;` needs parentheses around the body.

### Tier 3 — LFO Maker integration suite & parallel runs
```bash
# Run targeted LFO Maker tests in parallel (2 shards recommended on a 2-vCPU cloud VM)
reaper-sandbox --tests t_basic,t_timing --jobs 2

# Run the entire LFO Maker suite across 2 parallel shards
reaper-sandbox --all --jobs 2
```
A shard stops when one test runs longer than `--stall` seconds (default 240; it defaults to `--timeout` when that is given, so long recordings such as `--tests g_media --timeout 800` aren't cut short).
For wider parallelism (4+ runners), dispatch the GitHub Actions workflow `.github/workflows/reaper-sandbox.yml` (`gh workflow run reaper-sandbox.yml`; `-f verbose=true` prints every check).

## Critical Repository Conventions & Gotchas

### ReaPack packaging
- Every installable script/JSFX needs valid ReaPack metadata headers (`@description`, `@version`, `@author`, `@changelog`, optional `@provides`).
- Helper modules and test files must carry `@noindex` (or live in an ignored path listed in `.reapack-index.conf`).
- Always bump `@version` (or `//version:` in JSFX) and update `@changelog` when shipping user-facing changes, then run `reaper-check`.

### ReaScripts
- Keep pure logic testable without REAPER where practical and add regression cases to `tests/reascript_regressions.lua`.
- Balance `Undo_BeginBlock` / `Undo_EndBlock` and `PreventUIRefresh(1)` / `PreventUIRefresh(-1)` on every code path (including early returns and errors).
- Use `package.config:sub(1, 1)` (or forward slashes) so scripts work across Windows, macOS, and Linux.
- ReaImGui scripts check `reaper.ImGui_CreateContext` and use `reaper.ImGui_*` directly (avoid pulling in SWS unless explicitly required).

### JSFX (especially LFO Maker)
- **Maker Kit:** the shared UI lives in `Effects/Maker Kit/` (`maker_kit.jsfx-inc`, `maker_undo.jsfx-inc`; read its README). Each plugin folder that imports it holds a byte-identical copy because ReaPack installs packages separately. Edit only the `Effects/Maker Kit/` source, then run `bash .agents/sync-maker-kit.sh`; list the copies in the plugin's `//provides:`.
- **EEL2 names are case-insensitive:** `MKU_PEND` and `mku_pend`, or a local `shp` and a global `SHP`, are the same variable. Grep for case-only collisions when adding globals.
- Before modifying `Effects/LFO Maker/lfo_maker.jsfx` or its link service, read the sections of `Effects/LFO Maker/dev/README.md` the change needs, not the whole file (~73 KB): `grep -n '^##' "Effects/LFO Maker/dev/README.md"` lists them, then `view` a line range. Always read "Code structure" (the code map) and "EEL2 / JSFX pitfalls learned"; add "Parameter layout", "gmem protocol" (link service), "Undo", or "Tests" / "Writing tests" when the change touches them.
- **Dual generator rule:** In `lfo_maker.jsfx`, edit only the `a_` (audio thread) functions, then run `sync-lfo-gen` to regenerate the `u_` (UI thread) copy. EEL2 locals are not thread-safe across `@block`/`@gfx`.
- **Headless Dummy Audio:** Linux REAPER uses `linux_audio_mode=2` for Dummy Audio and `audiocloseinactive=0` so outputs do not freeze when the window isn't active.
- **If JSFX outputs stay 0 or frozen:** Check for EEL2 compile errors first (REAPER loads uncompiled JSFX silently with dead outputs).
