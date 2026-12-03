<#
.SYNOPSIS
  Enforces the team workflow on main: work happens on branches, changes land only through pull requests
  with one approving review, every review thread resolved, and a green "ci" check on an up-to-date branch.
  Also sets squash-only merging and deletes merged branches. Rule definition: planning/rulesets/protect-main.json.
  Safe to run again: an existing "Protect main" ruleset is updated in place.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\github\protect-main.ps1
#>
param([string]$Repo = "SecureDatabase-Inc/Roblox-plus-one-wings")
$ErrorActionPreference = "Continue"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$rulesetFile = Join-Path $root "planning\rulesets\protect-main.json"
$failures = 0

Write-Host "==> Merge settings" -ForegroundColor Cyan
& gh repo edit $Repo --enable-squash-merge --enable-merge-commit=false --enable-rebase-merge=false --delete-branch-on-merge 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) { Write-Host "    ok  squash merges only; merged branches are deleted" -ForegroundColor Green } else { Write-Host "    !!  could not change merge settings" -ForegroundColor Red; $failures++ }

Write-Host "==> Ruleset" -ForegroundColor Cyan
$name = (Get-Content -Raw -Encoding UTF8 $rulesetFile | ConvertFrom-Json).name
$existing = (& gh api "repos/$Repo/rulesets" 2>$null | ConvertFrom-Json) | Where-Object { $_.name -eq $name } | Select-Object -First 1
if ($existing) {
  $out = & gh api -X PUT "repos/$Repo/rulesets/$($existing.id)" --input $rulesetFile 2>&1 | Out-String
} else {
  $out = & gh api -X POST "repos/$Repo/rulesets" --input $rulesetFile 2>&1 | Out-String
}
if ($LASTEXITCODE -eq 0) {
  Write-Host "    ok  '$name' is active on main" -ForegroundColor Green
  Write-Host "        pull request + 1 approval + resolved threads + green 'ci' on an up-to-date branch; no force-push or deletion"
} else { Write-Host "    !!  $($out.Trim())" -ForegroundColor Red; $failures++ }

Write-Host ""
Write-Host "    https://github.com/$Repo/rules"
exit $failures
