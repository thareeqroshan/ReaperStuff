# Regenerates the window copy (u_) of the LFO Maker generator from the audio copy (a_).
# The a_ block runs from "function a_rnd" up to "function u_rnd"; the u_ block from there up to the
# "// ---------- lane settings" marker. Usage: .\sync_gen.ps1 [path\to\lfo_maker.jsfx] (default: this repo's)
param([string]$Path = (Join-Path $PSScriptRoot '..\lfo_maker.jsfx'))
$ErrorActionPreference = 'Stop'
$s = [IO.File]::ReadAllText($Path)
$a0 = $s.IndexOf('function a_rnd(')
$u0 = $s.IndexOf('function u_rnd(')
$u1 = $s.IndexOf('// ---------- lane settings')
if ($a0 -lt 0 -or $u0 -le $a0 -or $u1 -le $u0) { throw "generator markers not found in $Path" }
$a = $s.Substring($a0, $u0 - $a0)
$u = [regex]::Replace($a, '\ba_(\w+)\(', 'u_$1(')
$rest = $s.Substring($u1)
$new = $s.Substring(0, $u0) + $u + $rest
if ($new -ne $s) { [IO.File]::WriteAllText($Path, $new); Write-Host "u_ generator regenerated ($([regex]::Matches($a, '(?m)^function a_').Count) functions)" }
else { Write-Host 'u_ generator already in sync' }
