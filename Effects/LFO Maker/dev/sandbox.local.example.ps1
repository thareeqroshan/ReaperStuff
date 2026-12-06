# Optional local settings for sandbox.ps1. Copy this file to sandbox.local.ps1 next to it (git-ignored, so it applies
# to this checkout only) or to %LOCALAPPDATA%\LFO Maker dev\sandbox.local.ps1 (every checkout on this computer), or
# pass -LocalConfig <file>. Nothing here is needed: without it the sandbox runs as is. It is dot-sourced by
# sandbox.ps1 after its parameters are read, so it can look at them ($Tests, $ExtraTests, $Jsfx, $Service, ...).

# Extra files for the sandbox's REAPER resource folder: source file = destination, relative to that folder.
# For example a plugin your own tests use, or a cached plugin list so REAPER doesn't scan at startup:
# $LocalFiles = @{
#   'D:\my-effects\other_lfo.jsfx' = 'Effects\Mine\other_lfo.jsfx'
# }

# Extra environment variables for the sandbox REAPER (tests read them with os.getenv). -Env adds more per run.
# $LocalEnv = @{ MY_TOOL_DIR = 'D:\my-tool' }

# A focus guard: something that hands the keyboard focus back to your program if a sandbox window takes it while the
# tests run (the sandbox starts REAPER with -noactivate, but the FX windows the tests open can still come to the
# front). Four optional script blocks:
#   Before: before REAPER starts (e.g. remember the window in front)
#   Start:  param($ProcessId, $Root, $AllRuns) once the sandbox REAPER runs: its PID, its sandbox folder, and the folder
#           that holds every run's sandbox (other runs may be going at the same time: their windows aren't yours either)
#   Check:  every 100 ms; return a reason to stop the run, or nothing
#   Stop:   at the end; return lines to report (e.g. the times a sandbox window took the focus)
# $FocusGuard = @{
#   Before = { [MyGuard]::Remember() }
#   Start  = { param($ProcessId, $Root, $AllRuns) [MyGuard]::Start([uint32]$ProcessId, $AllRuns) }
#   Check  = { [MyGuard]::AbortReason() }
#   Stop   = { [MyGuard]::Stop(); [MyGuard]::Incidents() }
# }
