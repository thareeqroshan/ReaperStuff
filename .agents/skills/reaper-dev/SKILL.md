---
name: reaper-dev
description: Fast cloud iteration workflow for REAPER 7 ReaScripts (including ReaImGui GUIs) and JSFX plugins in thareeqroshan/ReaperStuff. Use whenever creating, modifying, debugging, visually verifying, testing, or releasing ReaScripts or JSFX in this repo.
---
# REAPER ReaScript & JSFX Cloud Iteration (`reaper-dev`)

Follow this workflow whenever working on ReaScripts (`ReaScripts/`), JSFX (`Effects/`), or tests (`tests/`, `Effects/LFO Maker/dev/`). Git, commit identity and ReaPack packaging rules are in `AGENTS.md`.

## 1. Fast Iteration Loops

### A. Iterating on ReaScripts (including ReaImGui GUIs)
1. Edit the script under `ReaScripts/` (keep paths cross-platform; balance `Undo_BeginBlock`/`Undo_EndBlock` and `PreventUIRefresh`).
2. Run fast syntax + unit checks (<1s):
   ```bash
   luac5.4 -p ReaScripts/<script>.lua
   lua5.4 tests/reascript_regressions.lua [optional-filter]
   ```
3. Verify inside real headless REAPER 7 (with `js_ReaScriptAPI` and `ReaImGui` loaded) and capture a screenshot of any GUI window:
   ```bash
   reaper-sandbox --reascript ReaScripts/<script>.lua \
     --setup /tmp/setup.lua \
     --shot gui_preview --wait 1.5
   ```
4. Inspect `Effects/LFO Maker/dev/shots/gui_preview.png` directly with `view` to verify layout, text wrapping, table columns, and controls.
5. Add unit/regression coverage in `tests/reascript_regressions.lua` for logic changes.

### B. Iterating on JSFX (including LFO Maker)
1. For `Effects/LFO Maker/lfo_maker.jsfx`, read only the sections of `Effects/LFO Maker/dev/README.md` the change needs (`grep -n '^##'` lists them; always "Code structure" and "EEL2 / JSFX pitfalls learned"). Edit only the `a_` generator functions, then regenerate `u_`:
   ```bash
   sync-lfo-gen
   ```
2. Quick compile + audio + `@gfx` screenshot check (~8s) for any JSFX:
   ```bash
   reaper-sandbox --jsfx Effects/<path>/<plugin>.jsfx --param 8=0 --shot jsfx_preview
   ```
3. Inspect `Effects/LFO Maker/dev/shots/jsfx_preview.png` directly with `view`.
4. For LFO Maker changes, run relevant integration tests in parallel (max `--jobs 2` on a 2-vCPU cloud VM):
   ```bash
   reaper-sandbox --tests t_basic,t_timing --jobs 2
   ```
   For the full suite across 4 parallel cloud runners, trigger GitHub Actions:
   ```bash
   gh workflow run reaper-sandbox.yml --ref <branch>   # -f verbose=true prints every check
   ```

### C. Reading `reaper-sandbox` output
- By default it prints failed checks (in suite runs each one names its test, e.g. `FAIL [t_timing] …`), the failed tests' log lines (every log line for `--jsfx` / `--reascript` / `--script`) and a `[summary]` line. `--verbose` prints every check and log line.
- A failed suite run ends with `[rerun] reaper-sandbox --tests …`: rerun just those tests.
- A run that doesn't finish (timeout, stall, REAPER exiting) reports the checks that finished, names the test that was running and the tests that didn't run, prints the tail of `reaper.log` and `dialogs.txt`, and keeps its sandbox (path printed; `out/` has `progress.jsonl`, `reaper.log`, `dialogs.txt`). Delete it when done.
- `--stall SEC` stops a suite shard when one test runs longer than SEC (default 240; defaults to `--timeout` when that is given, 0 = off).

## 2. Before Every Push
```bash
reaper-check            # prints FAIL lines and the summary; --verbose lists every passing regression test
```
Confirm it passes with 0 failures before opening/merging the PR.
