<#
.SYNOPSIS
  Sets up the +1 Wings repository on GitHub from the planning files in planning/:
  commits pending changes, creates the organization repository, pushes the full history,
  and creates the labels, milestones and issues. Safe to run again: anything that already
  exists is updated or skipped, never duplicated.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\github\bootstrap.ps1
  powershell -ExecutionPolicy Bypass -File tools\github\bootstrap.ps1 -Org SecureDatabase-Inc -Repo Roblox-plus-one-wings -Visibility public

  Runs as whoever is signed in to git and the GitHub CLI (gh), so commits, the repository,
  labels, milestones and issues are all attributed to that account. Needs git and gh 2.x.
#>
param(
  [string]$Org = "SecureDatabase-Inc",
  [string]$Repo = "Roblox-plus-one-wings",
  [ValidateSet("public", "private")][string]$Visibility = "public",
  [string]$CommitMessage = "chore(github): add issue and PR templates, contributing guide, roadmap and planning-as-code"
)

# "Continue": Windows PowerShell 5.1 turns git's normal progress output on stderr into errors under "Stop".
# Failures are detected from exit codes instead (see Run).
$ErrorActionPreference = "Continue"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $root
$plan = Join-Path $root "planning"
$full = "$Org/$Repo"
$log = Join-Path $PSScriptRoot "bootstrap.log"
Start-Transcript -Path $log -Force | Out-Null

function Step($text) { Write-Host ""; Write-Host "==> $text" -ForegroundColor Cyan }
function Ok($text) { Write-Host "    ok  $text" -ForegroundColor Green }
function Skip($text) { Write-Host "    --  $text" -ForegroundColor DarkGray }
function Fail($text) { Write-Host "    !!  $text" -ForegroundColor Red; $script:failures++ }
function ReadJson($path) { Get-Content -Raw -Encoding UTF8 -ErrorAction Stop $path | ConvertFrom-Json -ErrorAction Stop }
# run a native command, return its output, and throw with the output if it fails
function Run {
  param([string]$exe, [string[]]$argv)
  $out = & $exe @argv 2>&1 | ForEach-Object { "$_" } | Out-String
  if ($LASTEXITCODE -ne 0) { throw "$exe $($argv -join ' ') failed: $out" }
  return $out.Trim()
}
$failures = 0

try {
  Step "Checking git and the GitHub CLI"
  Run git @("--version") | Out-Null
  $who = Run gh @("api", "user", "--jq", ".login")
  Ok "signed in to GitHub as $who"
  $email = (& git config user.email) 2>$null
  Ok "git commits will be authored as $(& git config user.name) <$email>"

  Step "Committing local changes"
  # Studio's lock file must never be tracked
  & git rm --cached --quiet --ignore-unmatch "PlusOneWings.rbxlx.lock" | Out-Null
  Run git @("add", "-A") | Out-Null
  $pending = & git status --porcelain
  if ($pending) {
    Run git @("commit", "-q", "-m", $CommitMessage) | Out-Null
    Ok (Run git @("log", "-1", "--oneline"))
  } else { Skip "nothing to commit" }

  Step "Creating $full"
  $exists = $true
  & gh repo view $full --json name 2>$null | Out-Null
  if ($LASTEXITCODE -ne 0) { $exists = $false }
  if ($exists) { Skip "repository already exists" }
  else {
    Run gh @("repo", "create", $full, "--$Visibility",
      "--description", "+1 WINGS: a Roblox simulator where every tap is +1 Wing Power. Server-authoritative Luau, built from code.") | Out-Null
    Ok "created https://github.com/$full ($Visibility)"
  }
  Run gh @("repo", "edit", $full, "--add-topic", "roblox", "--add-topic", "luau", "--add-topic", "roblox-game",
    "--add-topic", "simulator", "--add-topic", "game-development", "--enable-wiki=false") | Out-Null
  Ok "topics set"

  Step "Pushing the full history"
  $remotes = & git remote
  $url = "https://github.com/$full.git"
  if ($remotes -contains "org") { Run git @("remote", "set-url", "org", $url) | Out-Null }
  else { Run git @("remote", "add", "org", $url) | Out-Null }
  Run git @("push", "-u", "org", "main") | Out-Null
  Ok "main pushed to $url"
  if ($remotes -contains "origin") {
    & git push origin main 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { Ok "main also pushed to origin (personal repository)" } else { Skip "origin not updated" }
  }

  Step "Labels"
  foreach ($l in (ReadJson (Join-Path $plan "labels.json"))) {
    try {
      Run gh @("label", "create", $l.name, "--repo", $full, "--color", $l.color, "--description", $l.description, "--force") | Out-Null
      Ok $l.name
    } catch { Fail "$($l.name): $_" }
  }
  # GitHub's defaults that the typed labels replace
  foreach ($old in @("bug", "enhancement", "documentation")) {
    & gh label delete $old --repo $full --yes 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { Ok "removed default label '$old'" }
  }

  Step "Milestones"
  $existing = (Run gh @("api", "repos/$full/milestones?state=all&per_page=100")) | ConvertFrom-Json
  foreach ($m in (ReadJson (Join-Path $plan "milestones.json"))) {
    $found = $existing | Where-Object { $_.title -eq $m.title } | Select-Object -First 1
    if ($found) {
      Run gh @("api", "-X", "PATCH", "repos/$full/milestones/$($found.number)", "-f", "description=$($m.description)",
        "-f", "due_on=$($m.due_on)", "-f", "state=$($m.state)") | Out-Null
      Ok "$($m.title) (updated)"
    } else {
      Run gh @("api", "-X", "POST", "repos/$full/milestones", "-f", "title=$($m.title)", "-f", "description=$($m.description)",
        "-f", "due_on=$($m.due_on)", "-f", "state=$($m.state)") | Out-Null
      Ok $m.title
    }
  }

  Step "Issues"
  $issues = ReadJson (Join-Path $plan "issues.json")
  $current = (Run gh @("issue", "list", "--repo", $full, "--state", "all", "--limit", "500", "--json", "number,title")) | ConvertFrom-Json
  $numbers = @{}
  foreach ($i in $issues) {
    $have = $current | Where-Object { $_.title -eq $i.title } | Select-Object -First 1
    if ($have) { $numbers[$i.key] = $have.number }
  }
  # epics last, so their checklists can link the real issue numbers
  $ordered = @($issues | Where-Object { -not $_.epicOf }) + @($issues | Where-Object { $_.epicOf })
  foreach ($i in $ordered) {
    if ($numbers.ContainsKey($i.key)) { Skip "#$($numbers[$i.key]) $($i.title)"; continue }
    $bodyPath = Join-Path $plan ("issues\" + $i.key + ".md")
    $body = Get-Content -Raw -Encoding UTF8 -ErrorAction Stop $bodyPath
    if ($i.epicOf) {
      $lines = @()
      foreach ($c in $issues) {
        if ($c.key -ne $i.key -and $c.key.StartsWith($i.epicOf) -and $numbers.ContainsKey($c.key)) { $lines += "- [ ] #$($numbers[$c.key])" }
      }
      $body = $body.Replace("{{CHECKLIST}}", ($lines -join "`n"))
    }
    $tmp = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmp, $body, (New-Object System.Text.UTF8Encoding($false)))
    try {
      $argv = @("issue", "create", "--repo", $full, "--title", $i.title, "--body-file", $tmp, "--milestone", $i.milestone)
      foreach ($lb in $i.labels) { $argv += @("--label", $lb) }
      $url = ((Run gh $argv) -split "`r?`n" | Where-Object { $_ -match "^https://" } | Select-Object -Last 1).Trim()
      $numbers[$i.key] = [int]($url.Split("/")[-1])
      Ok "#$($numbers[$i.key]) $($i.title)"
    } catch { Fail "$($i.title): $_" }
    finally { Remove-Item $tmp -ErrorAction SilentlyContinue }
  }

  Step "Done"
  Write-Host "    Repository: https://github.com/$full"
  Write-Host "    Issues:     https://github.com/$full/issues"
  Write-Host "    Milestones: https://github.com/$full/milestones"
  if ($failures -gt 0) { Write-Host "    $failures step(s) failed: see $log" -ForegroundColor Yellow }
} catch {
  Write-Host ""
  Write-Host "Stopped: $_" -ForegroundColor Red
  $failures++
} finally {
  Stop-Transcript | Out-Null
}
exit $failures
