#!/usr/bin/env pwsh
# apply-template.ps1 - fill the AI-Native Workspace template from template.config.json (run once per project).
[CmdletBinding()]
param(
  [string]$Config,
  [string]$Root,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = Join-Path $PSScriptRoot '..' }
$Root = (Resolve-Path -LiteralPath $Root).ProviderPath
if (-not $Config) { $Config = Join-Path $Root 'template.config.json' }
$cfg = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Config).ProviderPath) | ConvertFrom-Json

function Resolve-Val($v, $services) {
  if ($v -is [string] -and $v.StartsWith('@svc:')) {
    $p = $v.Substring(5).Split(':')                       # key:field
    $svc = $services | Where-Object { $_.key -eq $p[0] } | Select-Object -First 1
    if ($p.Count -ne 2 -or $null -eq $svc -or -not $svc.PSObject.Properties[$p[1]]) {
      throw "Invalid service mapping: $v"
    }
    return [string]$svc.($p[1])
  }
  return [string]$v
}

# -- scalar replacement map --
$map = [ordered]@{}
foreach ($p in $cfg.scalars.PSObject.Properties)  { $map["{{$($p.Name)}}"] = [string]$p.Value }
foreach ($p in $cfg.tokenMap.PSObject.Properties) { $map["{{$($p.Name)}}"] = Resolve-Val $p.Value $cfg.services }

# -- generated blocks --
$TIERS = 'frontend','bff','gateway','domain','integration','infra'
function Sort-ByTier($services) {
  # stable: tier order from $TIERS, manifest order within a tier (Sort-Object is NOT stable)
  $ordered = @()
  foreach ($t in $TIERS) { $ordered += @($services | Where-Object { [string]$_.tier -eq $t }) }
  $ordered += @($services | Where-Object { $TIERS -notcontains [string]$_.tier })   # unknown tiers last
  $ordered
}
function New-RegistryBlock($services) {
  $sb = [System.Text.StringBuilder]::new()
  [void]$sb.AppendLine('| Key | Service | Tier | Stack | Repo | Base URL env |')
  [void]$sb.AppendLine('|-----|---------|------|-------|------|--------------|')
  foreach ($s in (Sort-ByTier $services)) {
    [void]$sb.AppendLine("| ``$($s.key)`` | $($s.name) | $($s.tier) | $($s.stack) | ``$($s.repo)`` | ``$($s.baseUrlEnv)`` |")
  }
  $sb.ToString().TrimEnd()
}
function New-EnvBlock($cfg) {
  $sb = [System.Text.StringBuilder]::new()
  foreach ($t in $TIERS) {
    $svc = @($cfg.services | Where-Object { [string]$_.tier -eq $t })
    if ($svc.Count -eq 0) { continue }
    [void]$sb.AppendLine("**$t**"); [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| Service | Env var | Value |')
    [void]$sb.AppendLine('|---------|---------|-------|')
    foreach ($s in $svc) { [void]$sb.AppendLine("| $($s.name) | ``$($s.baseUrlEnv)`` | ``{{host}}:{{port}}`` |") }
    [void]$sb.AppendLine('')
  }
  [void]$sb.AppendLine('**datastore**'); [void]$sb.AppendLine('')
  [void]$sb.AppendLine('| Store | Env vars |'); [void]$sb.AppendLine('|-------|----------|')
  foreach ($d in $cfg.datastores) {
    $x = $d.envPrefix
    [void]$sb.AppendLine("| $($d.type) | ``${x}_HOST`` ``${x}_PORT`` ``${x}_USER`` ``${x}_PASSWORD`` |")
  }
  [void]$sb.AppendLine(''); [void]$sb.AppendLine('**messaging**'); [void]$sb.AppendLine('')
  [void]$sb.AppendLine('| Type | Env var |'); [void]$sb.AppendLine('|------|---------|')
  foreach ($m in $cfg.messaging) { [void]$sb.AppendLine("| $($m.type) | ``$($m.env)`` |") }
  $sb.ToString().TrimEnd()
}
# ASCII-only output: this file has no BOM, PS 5.1 would garble non-ASCII string literals
function New-PluginHintsBlock($cfg) {
  $stacks = (@($cfg.services | ForEach-Object { [string]$_.stack }) + @($cfg.datastores | ForEach-Object { [string]$_.type })) -join ' '
  $tiers  = @($cfg.services | ForEach-Object { [string]$_.tier })
  $lsp = @()
  if ($stacks -match '\bGo\b|Golang')                                        { $lsp += '`gopls-lsp`' }
  if ($stacks -match 'TypeScript|JavaScript|React|Next|Node|NestJS|Express|Vue|Angular') { $lsp += '`typescript-lsp`' }
  if ($stacks -match '\.NET|C#|dotnet|ASP\.NET')                              { $lsp += '`csharp-lsp`' }
  if ($stacks -match 'Python|Django|FastAPI|Flask')                           { $lsp += '`pyright-lsp`' }
  $lines = @()
  if ($lsp.Count) { $lines += "LSP auto-diagnostics: $($lsp -join ', ')." }
  if ($stacks -match '\.NET|C#|SQL ?Server|MSSQL|Azure') { $lines += '.NET / SQL Server / Azure docs -> `microsoft-docs:microsoft-docs`.' }
  if (@($tiers | Where-Object { $_ -in 'bff','gateway','domain','integration' }).Count) { $lines += 'Backend diff review -> add agent `pr-review-toolkit:silent-failure-hunter`.' }
  if ($tiers -contains 'integration' -or $tiers -contains 'gateway') { $lines += 'Integration / auth / credential flows -> `claude-security:claude-security`.' }
  if ($tiers -contains 'frontend') { $lines += 'New UI -> `anthropic-skills:frontend-design`; UI review -> `design:accessibility-review`, `design:ux-copy`.' }
  if (-not $lines.Count) { $lines += 'Nothing inferred from services[].stack - add project-specific plugins by hand below this block.' }
  ($lines | ForEach-Object { "- $_" }) -join "`n"
}
# -- process *.md files --
. (Join-Path $PSScriptRoot 'workspace-files.ps1')
$agentsSource = [IO.File]::ReadAllText((Get-WorkspacePath $Root 'AGENTS.md'))
foreach ($k in $map.Keys) { $agentsSource = $agentsSource.Replace($k, $map[$k]) }
$blocks = @{
  'services-registry' = (New-RegistryBlock $cfg.services)
  'env'               = (New-EnvBlock $cfg)
  'plugin-hints'      = (New-PluginHintsBlock $cfg)
  'service-rules'     = (Get-PortableServiceRules $agentsSource)
}
$files = @(Get-ScaffoldFiles $Root)
$stampPath = Get-WorkspacePath $Root '.template-version'
$generatedFiles = @{}
foreach ($block in (Get-GeneratedScaffoldBlocks $Root)) { $generatedFiles[$block.Path] = $block }
$utf8 = New-Object System.Text.UTF8Encoding($false)
$changed = @()
foreach ($f in $files) {
  $orig = [System.IO.File]::ReadAllText($f.FullName)
  $text = $orig
  foreach ($k in $map.Keys) { $text = $text.Replace($k, $map[$k]) }
  $block = $generatedFiles[$f.FullName]
  if ($block) {
    $newline = if ($orig.Contains("`r`n")) { "`r`n" } else { "`n" }
    $body = $blocks[$block.Name] -replace '\r?\n', $newline
    $replacement = @($block.Begin, $body, $block.End) -join $newline
    $text = [regex]::Replace($text, $block.Pattern, { param($match) $replacement })
  }
  if ($text -ne $orig) {
    $changed += $f.FullName
    if (-not $DryRun) { [System.IO.File]::WriteAllText($f.FullName, $text, $utf8) }
  }
}

Write-Host "apply-template: $($changed.Count) file(s) " -NoNewline -ForegroundColor Cyan
Write-Host $(if ($DryRun) { '(dry-run, not written)' } else { 'updated' }) -ForegroundColor Cyan
$changed | ForEach-Object { Write-Host "  $($_.Substring($Root.Length+1))" }

# -- stamp template version (survives deleting template.config.json/this script later) --
if (-not $DryRun) {
  $ver = if ($cfg.PSObject.Properties.Name -contains 'templateVersion') { [string]$cfg.templateVersion } else { 'unknown' }
  $stamp = "templateVersion=$ver`nappliedAt=$(Get-Date -Format 'yyyy-MM-dd')`n"
  [System.IO.File]::WriteAllText($stampPath, $stamp, $utf8)
  Write-Host "Stamped .template-version (templateVersion=$ver)" -ForegroundColor DarkGray
}

Write-Host "`nNext: run scripts/validate-template.ps1." -ForegroundColor DarkGray
