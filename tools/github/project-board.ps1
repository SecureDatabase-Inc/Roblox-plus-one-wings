<#
.SYNOPSIS
  Creates (or updates) the "+1 Wings Roadmap" GitHub Project for the organization from planning/project.json:
  status workflow, Priority / Size / Estimate / date fields, two-week Sprints, and every issue and open pull
  request placed with its status, priority, size, estimate, target date and sprint. Safe to run again.

.NOTES
  Needs the GitHub CLI with the "project" scope. If it's missing the script runs
  `gh auth refresh -s project`, which asks you to confirm in the browser (you enter the code yourself).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\github\project-board.ps1
#>
param(
  [string]$Org = "SecureDatabase-Inc",
  [string]$Repo = "SecureDatabase-Inc/Roblox-plus-one-wings"
)
$ErrorActionPreference = "Continue"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$cfg = Get-Content -Raw -Encoding UTF8 -ErrorAction Stop (Join-Path $root "planning\project.json") | ConvertFrom-Json
$plan = Get-Content -Raw -Encoding UTF8 -ErrorAction Stop (Join-Path $root "planning\issues.json") | ConvertFrom-Json
$failures = 0
function Step($t) { Write-Host ""; Write-Host "==> $t" -ForegroundColor Cyan }
function Ok($t) { Write-Host "    ok  $t" -ForegroundColor Green }
function Warn($t) { Write-Host "    !!  $t" -ForegroundColor Yellow; $script:failures++ }
function Die($t) { Write-Host "    !!  $t" -ForegroundColor Red; exit 1 }

# GraphQL helper: sends {query, variables} as JSON and returns .data (throws on errors)
function GQL([string]$query, $vars) {
  if ($null -eq $vars) { $vars = @{} }
  $tmp = [IO.Path]::GetTempFileName()
  $json = @{ query = $query; variables = $vars } | ConvertTo-Json -Depth 20 -Compress
  [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
  $out = & gh api graphql --input $tmp 2>&1 | ForEach-Object { "$_" } | Out-String
  $code = $LASTEXITCODE
  Remove-Item $tmp -ErrorAction SilentlyContinue
  if ($code -ne 0) { throw $out.Trim() }
  $res = $out | ConvertFrom-Json
  if ($res.errors) { throw ($res.errors | ForEach-Object { $_.message }) -join "; " }
  return $res.data
}
function Options($list) {
  $arr = @()
  foreach ($o in $list) { $arr += @{ name = $o.name; color = $o.color; description = $o.description } }
  return ,$arr
}

Step "GitHub CLI access"
$status = & gh auth status 2>&1 | Out-String
if ($status -notmatch "'project'") {
  Write-Host "    The GitHub CLI needs the 'project' permission. Follow the prompt: press Enter, then approve in the browser."
  & gh auth refresh -h github.com -s project
  if ($LASTEXITCODE -ne 0) { Die "could not add the 'project' permission" }
}
Ok "signed in as $(& gh api user --jq .login)"

Step "Project '$($cfg.title)'"
$ids = GQL 'query($org:String!,$owner:String!,$name:String!){ organization(login:$org){ id } repository(owner:$owner,name:$name){ id } }' `
  @{ org = $Org; owner = $Repo.Split("/")[0]; name = $Repo.Split("/")[1] }
$orgId = $ids.organization.id
$repoId = $ids.repository.id
$found = (GQL 'query($org:String!,$q:String!){ organization(login:$org){ projectsV2(first:50, query:$q){ nodes{ id title number url } } } }' `
  @{ org = $Org; q = $cfg.title }).organization.projectsV2.nodes | Where-Object { $_.title -eq $cfg.title } | Select-Object -First 1
if ($found) { $project = $found; Ok "exists: $($project.url)" }
else {
  $project = (GQL 'mutation($owner:ID!,$title:String!,$repo:ID!){ createProjectV2(input:{ownerId:$owner,title:$title,repositoryId:$repo}){ projectV2{ id title number url } } }' `
    @{ owner = $orgId; title = $cfg.title; repo = $repoId }).createProjectV2.projectV2
  Ok "created: $($project.url)"
}
$pid_ = $project.id
try {
  GQL 'mutation($p:ID!,$d:String!,$r:String!){ updateProjectV2(input:{projectId:$p,shortDescription:$d,readme:$r}){ projectV2{ id } } }' `
    @{ p = $pid_; d = $cfg.shortDescription; r = $cfg.readme } | Out-Null
  Ok "description and readme"
} catch { Warn "description/readme: $_" }
# visibility follows the organization's policy; members often can't make projects public, which is fine
if ($cfg.public) {
  try {
    GQL 'mutation($p:ID!){ updateProjectV2(input:{projectId:$p,public:true}){ projectV2{ id } } }' @{ p = $pid_ } | Out-Null
    Ok "public"
  } catch { Ok "kept private (the organization decides who can make projects public)" }
}
try {
  GQL 'mutation($p:ID!,$r:ID!){ linkProjectV2ToRepository(input:{projectId:$p,repositoryId:$r}){ repository{ id } } }' @{ p = $pid_; r = $repoId } | Out-Null
  Ok "linked to $Repo"
} catch { Ok "already linked to $Repo" }

$fieldsQuery = 'query($p:ID!){ node(id:$p){ ... on ProjectV2 { fields(first:50){ nodes{
  ... on ProjectV2FieldCommon { id name dataType }
  ... on ProjectV2SingleSelectField { options { id name } }
  ... on ProjectV2IterationField { configuration { iterations { id title startDate } } } } } } } }'
function Fields { return (GQL $fieldsQuery @{ p = $pid_ }).node.fields.nodes }
function FieldByName($name) { return (Fields) | Where-Object { $_.name -eq $name } | Select-Object -First 1 }

Step "Fields"
$st = FieldByName "Status"
$want = ($cfg.status | ForEach-Object { $_.name }) -join ","
$have = ($st.options | ForEach-Object { $_.name }) -join ","
if ($want -ne $have) {
  try {
    GQL 'mutation($f:ID!,$o:[ProjectV2SingleSelectFieldOptionInput!]){ updateProjectV2Field(input:{fieldId:$f,singleSelectOptions:$o}){ projectV2Field{ ... on ProjectV2SingleSelectField { id } } } }' `
      @{ f = $st.id; o = (Options $cfg.status) } | Out-Null
    Ok "Status: $($want -replace ',', ' -> ')"
  } catch { Warn "Status options: $_" }
} else { Ok "Status already set" }

foreach ($f in $cfg.fields) {
  if (FieldByName $f.name) { Ok "$($f.name) already exists"; continue }
  try {
    if ($f.type -eq "SINGLE_SELECT") {
      GQL 'mutation($p:ID!,$n:String!,$o:[ProjectV2SingleSelectFieldOptionInput!]){ createProjectV2Field(input:{projectId:$p,dataType:SINGLE_SELECT,name:$n,singleSelectOptions:$o}){ projectV2Field{ ... on ProjectV2SingleSelectField { id } } } }' `
        @{ p = $pid_; n = $f.name; o = (Options $f.options) } | Out-Null
    } else {
      GQL ('mutation($p:ID!,$n:String!){ createProjectV2Field(input:{projectId:$p,dataType:' + $f.type + ',name:$n}){ projectV2Field{ ... on ProjectV2FieldCommon { id } } } }') `
        @{ p = $pid_; n = $f.name } | Out-Null
    }
    Ok "$($f.name) ($($f.type.ToLower()))"
  } catch { Warn "$($f.name): $_" }
}

$it = $cfg.iteration
$iters = @()
foreach ($x in $it.iterations) { $iters += @{ title = $x.title; startDate = $x.startDate; duration = [int]$x.duration } }
$existingIt = FieldByName $it.name
if ($existingIt) {
  $have = ($existingIt.configuration.iterations | ForEach-Object { "$($_.title)@$($_.startDate)" }) -join ","
  $want = ($it.iterations | ForEach-Object { "$($_.title)@$($_.startDate)" }) -join ","
  if ($have -ne $want) {
    # the sprint plan changed: replace the field (sprint values are set again below)
    try { GQL 'mutation($f:ID!){ deleteProjectV2Field(input:{fieldId:$f}){ clientMutationId } }' @{ f = $existingIt.id } | Out-Null; $existingIt = $null; Ok "$($it.name): replacing the old sprint plan" }
    catch { Warn "could not replace $($it.name): $_" }
  } else { Ok "$($it.name) already matches the plan" }
}
if (-not $existingIt) {
  try {
    GQL 'mutation($p:ID!,$n:String!,$c:ProjectV2IterationFieldConfigurationInput!){ createProjectV2Field(input:{projectId:$p,dataType:ITERATION,name:$n,iterationConfiguration:$c}){ projectV2Field{ ... on ProjectV2IterationField { id } } } }' `
      @{ p = $pid_; n = $it.name; c = @{ startDate = $it.startDate; duration = [int]$it.iterations[0].duration; iterations = $iters } } | Out-Null
    Ok "$($it.name): $(($it.iterations | ForEach-Object { "$($_.title) from $($_.startDate)" }) -join ', ')"
  } catch { Warn "$($it.name) field: $_" }
}

# field and option lookups
$all = Fields
function F($name) { return $all | Where-Object { $_.name -eq $name } | Select-Object -First 1 }
function Opt($field, $name) { if ($field) { return ($field.options | Where-Object { $_.name -eq $name } | Select-Object -First 1).id } }
$fStatus = F "Status"; $fPriority = F "Priority"; $fSize = F "Size"; $fEstimate = F "Estimate"; $fTarget = F "Target date"; $fSprint = F $it.name
function SetValue($item, $field, $value) {
  if (-not $field -or $null -eq $value -or $value -eq "") { return }
  GQL 'mutation($p:ID!,$i:ID!,$f:ID!,$v:ProjectV2FieldValue!){ updateProjectV2ItemFieldValue(input:{projectId:$p,itemId:$i,fieldId:$f,value:$v}){ projectV2Item{ id } } }' `
    @{ p = $pid_; i = $item; f = $field.id; v = $value } | Out-Null
}

Step "Issues and pull requests"
$issues = (& gh issue list --repo $Repo --state all --limit 500 --json id,number,title,state,labels,milestone | Out-String) | ConvertFrom-Json
$prs = (& gh pr list --repo $Repo --state open --limit 100 --json id,number,title | Out-String) | ConvertFrom-Json
$keyByTitle = @{}
foreach ($p in $plan) { $keyByTitle[$p.title] = $p.key }
foreach ($is in ($issues | Sort-Object number)) {
  try {
    $item = (GQL 'mutation($p:ID!,$c:ID!){ addProjectV2ItemById(input:{projectId:$p,contentId:$c}){ item{ id } } }' @{ p = $pid_; c = $is.id }).addProjectV2ItemById.item.id
    $labels = @($is.labels | ForEach-Object { $_.name })
    $pr = ($labels | Where-Object { $_ -like "priority: *" } | Select-Object -First 1)
    $sz = ($labels | Where-Object { $_ -like "size: *" } | Select-Object -First 1)
    $key = $keyByTitle[$is.title]
    $meta = if ($key) { $cfg.items.$key } else { $null }
    $statusName = if ($is.state -eq "CLOSED") { "Done" } elseif ($meta -and $meta.status) { $meta.status } else { "Backlog" }
    SetValue $item $fStatus @{ singleSelectOptionId = (Opt $fStatus $statusName) }
    if ($pr) { SetValue $item $fPriority @{ singleSelectOptionId = (Opt $fPriority ($pr -replace "priority: ", "")) } }
    if ($sz) {
      $s = $sz -replace "size: ", ""
      SetValue $item $fSize @{ singleSelectOptionId = (Opt $fSize $s) }
      SetValue $item $fEstimate @{ number = [double]$cfg.estimateDays.$s }
    }
    if ($is.milestone -and $is.milestone.dueOn) {
      $due = $is.milestone.dueOn
      $day = if ($due -is [datetime]) { $due.ToUniversalTime().ToString("yyyy-MM-dd") } else { "$due".Substring(0, 10) }
      SetValue $item $fTarget @{ date = $day }
    }
    if ($meta -and $meta.sprint -and $fSprint) {
      $iter = $fSprint.configuration.iterations | Where-Object { $_.title -eq "Sprint $($meta.sprint)" } | Select-Object -First 1
      if ($iter) { SetValue $item $fSprint @{ iterationId = $iter.id } }
    }
    Ok ("#{0,-3} {1,-12} {2}" -f $is.number, $statusName, $is.title)
  } catch { Warn "#$($is.number): $_" }
}
foreach ($p in $prs) {
  try {
    $item = (GQL 'mutation($p:ID!,$c:ID!){ addProjectV2ItemById(input:{projectId:$p,contentId:$c}){ item{ id } } }' @{ p = $pid_; c = $p.id }).addProjectV2ItemById.item.id
    SetValue $item $fStatus @{ singleSelectOptionId = (Opt $fStatus "In review") }
    Ok ("PR #{0,-3} In review    {1}" -f $p.number, $p.title)
  } catch { Warn "PR #$($p.number): $_" }
}

Step "Done"
Write-Host "    $($project.url)"
if ($failures -gt 0) { Write-Host "    $failures step(s) need attention (see above)" -ForegroundColor Yellow }
exit $failures
