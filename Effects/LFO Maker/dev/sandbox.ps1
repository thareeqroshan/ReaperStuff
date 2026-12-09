<#
.SYNOPSIS
  Runs the LFO Maker tests in a throw-away portable REAPER (the sandbox).

.DESCRIPTION
  Each run builds its own sandbox under %USERPROFILE%\AppData\LocalLow\LfoMakerSandbox\<run id> (Low integrity, so it
  cannot write to your REAPER folder), with Dummy Audio, js_ReaScriptAPI and your REAPER license copied from your REAPER
  resource folder, and starts it with -newinst -noactivate. Several runs can go at once (from different worktrees too):
  each one stops only its own REAPER, by PID, and deletes only its own folder (keep it with -Keep).

  The package is installed where ReaPack puts it: Effects\tRoshan Scripts\Effects\LFO Maker\lfo_maker.jsfx and
  Scripts\tRoshan Scripts\Effects\LFO Maker\tRoshan_LFO Maker - Link service.lua, by default from this repository (with
  the "Start link service with REAPER" action and its Functions\ helper, always from this repository).
  The sandbox's __startup.lua runs runner.lua with the tests (tests\t_*.lua), which write out\result.json. The script
  answers dialogs as the tests ask (T.answer; each answer is used once; a dialog nobody answered is cancelled after
  8 s, a Yes / No one with No), logs every dialog for T.dialogs, saves the screenshots they ask for (T.shot) to .\shots
  and prints every check. It exits with 0 when every check passed.

  Optional local settings (never committed): sandbox.local.ps1 next to this script, else
  %LOCALAPPDATA%\LFO Maker dev\sandbox.local.ps1, else the file given with -LocalConfig. See
  sandbox.local.example.ps1: a focus guard, extra files and environment variables for the sandbox.

.EXAMPLE
  .\sandbox.ps1
  Every test in tests\ (about 16 minutes).

.EXAMPLE
  .\sandbox.ps1 -Tests t_basic,t_knob
  Only these tests.

.EXAMPLE
  .\sandbox.ps1 -ExtraTests D:\my-lfo-tests -Tests t_mine
  A test from a folder outside the repository (without -Tests: every test here and there).
#>
[CmdletBinding()]
param(
  # test names (t_basic, ...); default: every t_*.lua in tests\ and in the -ExtraTests folders
  [string[]]$Tests = @(),
  # more folders of tests (t_*.lua and their helpers), e.g. local tests that aren't in the repository
  [string[]]$ExtraTests = @(),
  # default: this repository's files
  [string]$Jsfx = '',
  [string]$Service = '',
  # the LFO Maker as saved before Sync, Slew and Steps (state v3), for t_lanes' upgrade test
  [string]$Previous = '',
  [string]$ReaperDir = 'C:\Program Files\REAPER (x64)',
  # your REAPER resource folder: the license and js_ReaScriptAPI are copied from it
  [string]$ReaperResource = (Join-Path $env:APPDATA 'REAPER'),
  # the sandbox folder (must not exist yet); default: a new folder per run under AppData\LocalLow\LfoMakerSandbox
  [string]$Root = '',
  [string]$LocalConfig = '',
  [switch]$NoLocalConfig,
  # 0: 100 s a test + 60 s
  [int]$TimeoutSec = 0,
  # extra environment variables for the sandbox REAPER (tests read them with os.getenv)
  [hashtable]$Env = @{},
  # the dummy audio device (default 1024 samples at 44.1 kHz = 23.2 ms blocks)
  [int]$BlockSize = 0,
  [int]$SRate = 0,
  # where the screenshots go (default: shots\ next to this script)
  [string]$ShotsDir = '',
  # keep the sandbox folder after the run
  [switch]$Keep
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Jsfx) { $Jsfx = Join-Path $here '..\lfo_maker.jsfx' }
if (-not $Service) { $Service = Join-Path $here '..\tRoshan_LFO Maker - Link service.lua' }
if (-not $Previous) { $Previous = Join-Path $here 'fixtures\lfo_maker_v3.jsfx' }
if (-not $ShotsDir) { $ShotsDir = Join-Path $here 'shots' }

# ---------- local settings (optional; see sandbox.local.example.ps1)
$FocusGuard = $null; $LocalFiles = @{}; $LocalEnv = @{}
if (-not $NoLocalConfig) {
  if (-not $LocalConfig) {
    $LocalConfig = @((Join-Path $here 'sandbox.local.ps1'), (Join-Path $env:LOCALAPPDATA 'LFO Maker dev\sandbox.local.ps1')) |
      Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
  }
  if ($LocalConfig) { . $LocalConfig; Write-Host "[sandbox] local settings: $LocalConfig" }
}
function Invoke-Guard([string]$Name, [object[]]$Arguments = @()) {
  if ($FocusGuard -and $FocusGuard[$Name]) { & $FocusGuard[$Name] @Arguments }
}

# ---------- tests
$testDirs = @((Join-Path $here 'tests')) + @($ExtraTests | ForEach-Object { (Resolve-Path -LiteralPath $_).Path })
if (-not $Tests) {
  $Tests = @($testDirs | ForEach-Object { Get-ChildItem -LiteralPath $_ -Filter 't_*.lua' } | Sort-Object Name | ForEach-Object { $_.BaseName })
}
$Tests = @($Tests | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() -replace '\.lua$', '' } | Where-Object { $_ })
foreach ($t in $Tests) {
  if (-not ($testDirs | Where-Object { Test-Path -LiteralPath (Join-Path $_ "$t.lua") })) { throw "test '$t' not found in $($testDirs -join ', ')" }
}
if ($TimeoutSec -le 0) { $TimeoutSec = 100 * $Tests.Count + 60 }
foreach ($f in @($Jsfx, $Service, $Previous)) { if (-not (Test-Path -LiteralPath $f)) { throw "missing $f" } }

# ---------- window helper: finds the sandbox's windows, answers its dialogs, captures screenshots
Add-Type -AssemblyName System.Drawing
if (-not ('LfoSandboxWin' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class LfoSandboxWin {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  public class Win { public IntPtr Handle; public string Class; public string Title; public RECT Rect; }
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern int GetDlgCtrlID(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, StringBuilder l, uint flags, uint ms, out IntPtr r);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, string l, uint flags, uint ms, out IntPtr r);
  [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  const uint WM_SETTEXT = 0x000C, WM_GETTEXT = 0x000D, WM_COMMAND = 0x0111, SMTO_ABORTIFHUNG = 2;

  public static void DpiAware() { try { SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { } }
  static string Cls(IntPtr h) { var s = new StringBuilder(256); GetClassName(h, s, s.Capacity); return s.ToString(); }
  public static string Text(IntPtr h) {
    var s = new StringBuilder(2048); IntPtr r;
    SendMessageTimeout(h, WM_GETTEXT, new IntPtr(s.Capacity), s, SMTO_ABORTIFHUNG, 500, out r);
    return s.ToString();
  }
  // the visible top-level windows of a process (main window, FX windows, dialogs)
  public static List<Win> Visible(uint pid) {
    var list = new List<Win>();
    EnumWindows((h, l) => {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h)) {
        var t = new StringBuilder(512); GetWindowText(h, t, t.Capacity); RECT r; GetWindowRect(h, out r);
        list.Add(new Win { Handle = h, Class = Cls(h), Title = t.ToString(), Rect = r });
      }
      return true;
    }, IntPtr.Zero);
    return list;
  }
  public static List<IntPtr> Children(IntPtr parent) {
    var list = new List<IntPtr>();
    EnumChildWindows(parent, (h, l) => { list.Add(h); return true; }, IntPtr.Zero);
    return list;
  }
  public static string ChildTexts(IntPtr dlg) {
    var parts = new List<string>();
    foreach (var c in Children(dlg)) { var t = Text(c); if (t.Length > 0) parts.Add(t); }
    return string.Join(" | ", parts);
  }
  // a button is pressed by sending its command to the dialog, which works without activating the dialog (no focus taken)
  static string Press(IntPtr dlg, IntPtr btn, int id) {
    PostMessage(dlg, WM_COMMAND, new IntPtr(id & 0xFFFF), btn);
    return "pressed " + id;
  }
  static readonly Dictionary<string, int> StdIds = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase) {
    { "OK", 1 }, { "Cancel", 2 }, { "Abort", 3 }, { "Retry", 4 }, { "Ignore", 5 }, { "Yes", 6 }, { "No", 7 }
  };
  public static bool HasButton(IntPtr dlg, string name) {
    foreach (var c in Children(dlg)) {
      if (Cls(c) == "Button" && string.Equals(Text(c).Replace("&", "").Trim(), name, StringComparison.OrdinalIgnoreCase)) return true;
    }
    return false;
  }
  public static string ClickButton(IntPtr dlg, string name) {
    foreach (var c in Children(dlg)) {
      if (Cls(c) == "Button" && string.Equals(Text(c).Replace("&", "").Trim(), name, StringComparison.OrdinalIgnoreCase))
        return Press(dlg, c, GetDlgCtrlID(c));
    }
    int id;
    return StdIds.TryGetValue(name, out id) ? Press(dlg, IntPtr.Zero, id) : "no button " + name;
  }
  public static string ClickFirstButton(IntPtr dlg) {
    foreach (var c in Children(dlg)) { if (Cls(c) == "Button" && IsWindowVisible(c)) return Press(dlg, c, GetDlgCtrlID(c)); }
    return "no button";
  }
  public static string FillAndOk(IntPtr dlg, string text) {
    foreach (var c in Children(dlg)) {
      if (Cls(c) == "Edit") { IntPtr r; SendMessageTimeout(c, WM_SETTEXT, IntPtr.Zero, text, SMTO_ABORTIFHUNG, 500, out r); return Press(dlg, IntPtr.Zero, 1); }
    }
    return "no edit field";
  }
}
'@
}
[LfoSandboxWin]::DpiAware()

function Get-WindowBitmap($win) {
  $w = $win.Rect.Right - $win.Rect.Left; $h = $win.Rect.Bottom - $win.Rect.Top
  if ($w -le 0 -or $h -le 0) { return $null }
  $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp); $hdc = $g.GetHdc()
  [LfoSandboxWin]::PrintWindow($win.Handle, $hdc, 2) | Out-Null # PW_RENDERFULLCONTENT
  $g.ReleaseHdc($hdc); $g.Dispose()
  return $bmp
}

# ---------- the sandbox
$runId = '{0:yyyyMMdd-HHmmss}-{1}' -f (Get-Date), $PID
if (-not $Root) { $Root = Join-Path $env:USERPROFILE "AppData\LocalLow\LfoMakerSandbox\$runId" }
if (Test-Path -LiteralPath $Root) { throw "the sandbox folder already exists: $Root (each run needs a new one)" }
$app = Join-Path $Root 'REAPER'; $out = Join-Path $Root 'out'; $tdir = Join-Path $Root 'tests'
$fxDir = Join-Path $app 'Effects\tRoshan Scripts\Effects\LFO Maker'
$scDir = Join-Path $app 'Scripts\tRoshan Scripts\Effects\LFO Maker'
$proc = $null; $status = 'not started'; $fails = -1
try {
  foreach ($d in @($app, "$app\UserPlugins", "$app\Data", "$app\Effects\Probe", $fxDir, $scDir, $out, $tdir, "$Root\appdata", "$Root\localappdata", "$Root\temp")) {
    New-Item -ItemType Directory -Force $d | Out-Null
  }
  Copy-Item (Join-Path $ReaperDir 'reaper.exe') $app
  Get-ChildItem $ReaperDir -Filter *.dll | Copy-Item -Destination $app
  Copy-Item (Join-Path $ReaperDir 'Plugins') $app -Recurse
  $lic = Join-Path $ReaperResource 'reaper-license.rk'; if (Test-Path -LiteralPath $lic) { Copy-Item -LiteralPath $lic $app }
  $js = Join-Path $ReaperResource 'UserPlugins\reaper_js_ReaScriptAPI64.dll'
  if (Test-Path -LiteralPath $js) { Copy-Item -LiteralPath $js "$app\UserPlugins" }
  else { Write-Warning "js_ReaScriptAPI not found in $ReaperResource\UserPlugins: the tests that open the window need it (install it with ReaPack)" }
  Copy-Item -LiteralPath $Jsfx (Join-Path $fxDir 'lfo_maker.jsfx')
  # the Maker Kit copy it imports (ReaPack installs it next to the JSFX)
  Get-ChildItem (Split-Path -Parent $here) -Filter *.jsfx-inc | Copy-Item -Destination $fxDir
  Copy-Item -LiteralPath $Previous (Join-Path $fxDir 'lfo_maker_v3.jsfx')
  Copy-Item -LiteralPath $Service (Join-Path $scDir 'tRoshan_LFO Maker - Link service.lua')
  # the package's other scripts, from this repository: the start-with-REAPER action and its helper
  $pkg = Split-Path -Parent $here
  Copy-Item -LiteralPath (Join-Path $pkg 'tRoshan_LFO Maker - Start link service with REAPER.lua') $scDir
  New-Item -ItemType Directory -Force (Join-Path $scDir 'Functions') | Out-Null
  Copy-Item -LiteralPath (Join-Path $pkg 'Functions\LFO Maker autostart.lua') (Join-Path $scDir 'Functions')
  Get-ChildItem (Join-Path $here 'probe') -Filter *.jsfx | Copy-Item -Destination "$app\Effects\Probe"
  foreach ($src in $LocalFiles.Keys) {
    $dst = Join-Path $app $LocalFiles[$src]
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    Copy-Item -LiteralPath $src $dst
  }
  Copy-Item (Join-Path $here 'runner.lua') $tdir
  foreach ($d in $testDirs) {
    foreach ($f in Get-ChildItem -LiteralPath $d -Filter *.lua) {
      if (Test-Path -LiteralPath (Join-Path $tdir $f.Name)) { throw "two test files named $($f.Name) (in $d and an earlier folder)" }
      Copy-Item -LiteralPath $f.FullName $tdir
    }
  }
  $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
  @(
    '[REAPER]', 'mixwnd_vis=0', 'wnd_x=40', 'wnd_y=40', 'wnd_w=1280', 'wnd_h=820', 'wnd_state=0',
    'vstpath64=', 'clap_path_win64=', 'lv2path_win64=;', 'vstfullstate=58181', 'dockheight=320', 'verchk=0',
    # keep the (dummy) audio device open while another program is in front: REAPER closes it by default when it is
    # stopped and not the active application, which freezes every LFO output
    'audiocloseinactive=0',
    '[audioconfig]', 'mode=4',
    $(if ($BlockSize -gt 0) { "dummy_blocksize=$BlockSize" }),
    $(if ($SRate -gt 0) { "dummy_srate=$SRate" }),
    '[verchk]', "lastt=$now"
  ) | Where-Object { $_ } | Set-Content -Path (Join-Path $app 'reaper.ini') -Encoding ascii
  [IO.File]::WriteAllText("$app\Scripts\__startup.lua", "dofile([==[$tdir\runner.lua]==])`r`n")
  $exe = Join-Path $app 'reaper.exe'
  $label = (icacls $exe) -join ' '
  if ($label -notmatch 'Low Mandatory Level') { throw "the sandbox reaper.exe is not Low integrity; refusing to run ($label)" }

  $vars = @{
    LFO_OUT = $out; LFO_TDIR = $tdir; LFO_TESTS = ($Tests -join ',')
    APPDATA = "$Root\appdata"; LOCALAPPDATA = "$Root\localappdata"; TEMP = "$Root\temp"; TMP = "$Root\temp"
  }
  foreach ($k in $LocalEnv.Keys) { $vars[$k] = "$($LocalEnv[$k])" }
  foreach ($k in $Env.Keys) { $vars[$k] = "$($Env[$k])" }
  $saved = @{}; foreach ($k in $vars.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k) }
  Invoke-Guard 'Before'
  try {
    foreach ($k in $vars.Keys) { [Environment]::SetEnvironmentVariable($k, $vars[$k]) }
    $proc = Start-Process -FilePath $exe -ArgumentList '-newinst', '-nosplash', '-noactivate', '-new' -PassThru
  } finally { foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) } }
  $procId = $proc.Id
  Invoke-Guard 'Start' @($procId, $Root, (Split-Path -Parent $Root))
  Start-Sleep -Milliseconds 400
  if ((Get-Process -Id $procId).Path -ne $exe) { throw "unexpected REAPER path" }
  Write-Host "[sandbox] REAPER pid $procId in $Root"
  Write-Host "[sandbox] tests: $($Tests -join ', ') (timeout $TimeoutSec s)"

  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  $resultFile = Join-Path $out 'result.json'
  $dialogs = @{}; $pendingDlg = @{}; $usedAns = @{}
  $status = 'timeout'
  while ((Get-Date) -lt $deadline) {
    $abort = Invoke-Guard 'Check'; if ($abort) { $status = "focus guard: $abort"; break }
    if ($proc.HasExited) { $status = "REAPER exited (code $($proc.ExitCode))"; break }
    if (Test-Path $resultFile) { $status = 'done'; break }
    foreach ($w in [LfoSandboxWin]::Visible([uint32]$procId)) {
      if ($w.Class -eq '#32770' -and $w.Title -notmatch '^JS:|^FX:|^VST' -and -not $dialogs.ContainsKey([int64]$w.Handle)) {
        $text = [LfoSandboxWin]::ChildTexts($w.Handle)
        # every dialog is logged when it first shows (T.dialogs counts them): "title<TAB>text"
        if (-not $pendingDlg.ContainsKey([int64]$w.Handle)) {
          Add-Content -LiteralPath (Join-Path $out 'dialogs.txt') -Value "$($w.Title)`t$($text -replace '\s+', ' ')" -Encoding utf8
        }
        # answers.txt (written by T.answer): "title substring<TAB>text to type" or "title substring<TAB>button:Yes";
        # each line answers one dialog, the first unused line whose title matches
        $ansFile = Join-Path $out 'answers.txt'
        $ans = $null
        if (Test-Path $ansFile) {
          $lines = @(Get-Content $ansFile)
          for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($usedAns.ContainsKey($i) -or $lines[$i] -notmatch "`t") { continue }
            if ($w.Title -like "*$(($lines[$i] -split "`t")[0])*") { $ans = $lines[$i]; $usedAns[$i] = 1; break }
          }
        }
        $auto = ($w.Title -eq 'Portable installation' -or $text -match 'audio device')
        if (-not $ans -and -not $auto) {
          if (-not $pendingDlg.ContainsKey([int64]$w.Handle)) { $pendingDlg[[int64]$w.Handle] = Get-Date; Write-Host "[sandbox] dialog '$($w.Title)': $($text -replace '\s+', ' ')" }
          if (((Get-Date) - $pendingDlg[[int64]$w.Handle]).TotalSeconds -lt 8) { continue }
          # a Yes / No message box has no Cancel and ignores it: No is its cancel
          $btn = if (-not [LfoSandboxWin]::HasButton($w.Handle, 'Cancel') -and [LfoSandboxWin]::HasButton($w.Handle, 'No')) { 'No' } else { 'Cancel' }
          Write-Host "[sandbox] dialog '$($w.Title)' unanswered for 8 s: pressing $btn"
          [LfoSandboxWin]::ClickButton($w.Handle, $btn) | Out-Null
        }
        $dialogs[[int64]$w.Handle] = 1
        $bmp = Get-WindowBitmap $w; if ($bmp) { $bmp.Save((Join-Path $out ("dialog_{0}.png" -f $dialogs.Count)), [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose() }
        if ($auto) { $r = [LfoSandboxWin]::ClickFirstButton($w.Handle); Write-Host "[sandbox] dialog '$($w.Title)' answered with its first button: $r" }
        elseif ($ans) {
          $val = ($ans -split "`t", 2)[1]
          if ($val -like 'button:*') { $r = [LfoSandboxWin]::ClickButton($w.Handle, $val.Substring(7)) } else { $r = [LfoSandboxWin]::FillAndOk($w.Handle, $val) }
          Write-Host "[sandbox] dialog '$($w.Title)' ($($text -replace '\s+', ' ')) answered '$val': $r"
        }
      }
    }
    foreach ($req in Get-ChildItem $out -Filter 'shotreq_*.txt' -ErrorAction SilentlyContinue) {
      $n = $req.BaseName -replace '^shotreq_', ''
      $lines = Get-Content -LiteralPath $req.FullName
      $name = $lines[0]; $title = $lines[1]
      $win = [LfoSandboxWin]::Visible([uint32]$procId) | Where-Object { $_.Title -like "*$title*" } | Select-Object -First 1
      $msg = 'no window'
      if ($win) {
        $bmp = Get-WindowBitmap $win
        if ($bmp) { $bmp.Save((Join-Path $out "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png); $msg = "ok $($bmp.Width)x$($bmp.Height)"; $bmp.Dispose() }
      }
      Remove-Item -LiteralPath $req.FullName
      Set-Content -LiteralPath (Join-Path $out "shotack_$n.txt") -Value $msg
    }
    Start-Sleep -Milliseconds 100
  }
} finally {
  if ($proc) {
    $inc = @(Invoke-Guard 'Stop')
    if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue; $proc.WaitForExit(10000) | Out-Null }
    if ($inc.Count) { Write-Host "[sandbox] focus incidents: $($inc.Count)"; $inc | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" } }
  }
  Write-Host "[sandbox] status: $status"
  $resultFile = Join-Path $out 'result.json'
  if (Test-Path -LiteralPath $resultFile) {
    $r = Get-Content -LiteralPath $resultFile -Raw | ConvertFrom-Json
    foreach ($c in $r.checks) { Write-Host ("  {0} {1}{2}" -f $(if ($c.ok) { 'PASS' } else { 'FAIL' }), $c.name, $(if ($c.detail) { "  -- $($c.detail)" } else { '' })) }
    if ($r.log) { Write-Host '[log]'; $r.log | ForEach-Object { Write-Host "  $_" } }
    $fails = @($r.checks | Where-Object { -not $_.ok }).Count
    Write-Host "[sandbox] $(@($r.checks).Count - $fails) passed, $fails failed"
  }
  $shots = Get-ChildItem -LiteralPath $out -Filter *.png -ErrorAction SilentlyContinue
  if ($shots) {
    New-Item -ItemType Directory -Force $ShotsDir | Out-Null
    $shots | ForEach-Object { Copy-Item $_.FullName (Join-Path $ShotsDir $_.Name) -Force }
    Write-Host "[sandbox] screenshots copied to $([IO.Path]::GetFullPath($ShotsDir)): $($shots.Name -join ', ')"
  }
  if ($proc) {
    $mine = @('Effects\tRoshan Scripts\Effects\LFO Maker', 'Scripts\tRoshan Scripts\Effects\LFO Maker', 'Data\LFO Maker', 'Scripts\__startup.lua') |
      ForEach-Object { Join-Path $ReaperResource $_ } | Where-Object { Test-Path -LiteralPath $_ }
    $changed = @($mine | ForEach-Object { Get-ChildItem -LiteralPath $_ -File -Recurse } | Where-Object { $_.LastWriteTime -gt $proc.StartTime })
    if ($changed) { Write-Host "[sandbox] WARNING real files changed during the run: $($changed.FullName -join ', ')" }
  }
  if ($Keep) { Write-Host "[sandbox] kept $Root" }
  elseif (Test-Path -LiteralPath $Root) {
    for ($i = 0; $i -lt 5 -and (Test-Path -LiteralPath $Root); $i++) {
      Remove-Item -LiteralPath $Root -Recurse -Force -ErrorAction SilentlyContinue
      if (Test-Path -LiteralPath $Root) { Start-Sleep -Seconds 1 }
    }
    if (Test-Path -LiteralPath $Root) { Write-Warning "could not delete $Root" }
  }
}
exit $(if ($status -eq 'done' -and $fails -eq 0) { 0 } else { 1 })
