<#
.SYNOPSIS
  Assigns a GitHub user to a set of issues (by default the University of Ghana campus world: epic #16 and #1-#9).
  GitHub only lets people with access to the repository be assigned; anyone else is reported, not invited.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\github\assign.ps1 -User NANAOBENG1234
  powershell -ExecutionPolicy Bypass -File tools\github\assign.ps1 -User someone -Issues 10,11
#>
param(
  [Parameter(Mandatory = $true)][string]$User,
  [int[]]$Issues = @(16, 1, 2, 3, 4, 5, 6, 7, 8, 9),
  [string]$Repo = "SecureDatabase-Inc/Roblox-plus-one-wings"
)
$ErrorActionPreference = "Continue"
$log = Join-Path $PSScriptRoot "assign.log"
Start-Transcript -Path $log -Force | Out-Null
$failures = 0

Write-Host "==> Checking that $User can be assigned in $Repo" -ForegroundColor Cyan
& gh api "repos/$Repo/assignees/$User" --silent 2>$null
if ($LASTEXITCODE -ne 0) {
  Write-Host "    !!  $User has no access to $Repo yet, so GitHub won't accept them as an assignee." -ForegroundColor Red
  Write-Host "        Add them to the SecureDatabase-Inc organization (or as a repository collaborator), then run this again."
  $failures = 1
} else {
  Write-Host "    ok  $User can be assigned" -ForegroundColor Green
  Write-Host ""
  Write-Host "==> Assigning issues" -ForegroundColor Cyan
  foreach ($n in $Issues) {
    $out = & gh issue edit $n --repo $Repo --add-assignee $User 2>&1 | ForEach-Object { "$_" } | Out-String
    if ($LASTEXITCODE -eq 0) { Write-Host "    ok  #$n" -ForegroundColor Green }
    else { Write-Host "    !!  #${n}: $($out.Trim())" -ForegroundColor Red; $failures++ }
  }
}
Write-Host ""
Write-Host "    https://github.com/$Repo/issues?q=assignee%3A$User"
Stop-Transcript | Out-Null
exit $failures
