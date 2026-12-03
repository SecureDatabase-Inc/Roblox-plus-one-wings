<#
.SYNOPSIS
  Makes the repository's milestones match planning/milestones.json (title, description, due date, state).
  Creates missing ones and updates existing ones; never deletes. Safe to run again.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\github\sync-milestones.ps1
#>
param([string]$Repo = "SecureDatabase-Inc/Roblox-plus-one-wings")
$ErrorActionPreference = "Continue"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$wanted = Get-Content -Raw -Encoding UTF8 -ErrorAction Stop (Join-Path $root "planning\milestones.json") | ConvertFrom-Json
$failures = 0
Write-Host "==> Milestones" -ForegroundColor Cyan
$existing = (& gh api "repos/$Repo/milestones?state=all&per_page=100" | Out-String) | ConvertFrom-Json
foreach ($m in $wanted) {
  $found = $existing | Where-Object { $_.title -eq $m.title } | Select-Object -First 1
  if ($found) {
    & gh api -X PATCH "repos/$Repo/milestones/$($found.number)" -f "description=$($m.description)" -f "due_on=$($m.due_on)" -f "state=$($m.state)" --silent 2>&1 | Out-Null
  } else {
    & gh api -X POST "repos/$Repo/milestones" -f "title=$($m.title)" -f "description=$($m.description)" -f "due_on=$($m.due_on)" -f "state=$($m.state)" --silent 2>&1 | Out-Null
  }
  if ($LASTEXITCODE -eq 0) { Write-Host ("    ok  {0}  due {1}  ({2})" -f $m.title, $m.due_on.Substring(0, 10), $m.state) -ForegroundColor Green }
  else { Write-Host "    !!  $($m.title)" -ForegroundColor Red; $failures++ }
}
exit $failures
