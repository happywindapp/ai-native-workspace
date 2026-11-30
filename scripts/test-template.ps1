# Exercise the scaffold and a separate Git root without touching real service repositories.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'workspace-files.ps1')
$hub = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$scratch = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $scratch ("ai-native-template-" + [guid]::NewGuid().ToString('N'))

function Assert-Rejected([scriptblock]$Operation, [string]$Message) {
  try { & $Operation } catch {
    if ($_.Exception.Message -notlike "*$Message*") { throw }
    return
  }
  throw "Expected rejection: $Message"
}

try {
  $scaffold = Join-Path $fixture 'hub'
  [void][IO.Directory]::CreateDirectory($scaffold)
  $scaffoldFiles = @(Get-ScaffoldFiles $hub | ForEach-Object { $_.FullName.Substring($hub.Length + 1).Replace('\', '/') })
  $scaffoldFiles += @('template.config.json', 'README.md', '.gitignore', '.gitattributes', '.vscode/settings.json', '.claude/settings.json', '.agents/skills/README.md')
  foreach ($skill in (Get-SharedSkillFiles $hub)) {
    $scaffoldFiles += ".agents/skills/$($skill.RelativePath)"
    $scaffoldFiles += ".claude/skills/$($skill.RelativePath)"
  }
  $scaffoldFiles += '.claude/skills/.shared-skills.json'
  foreach ($folder in 'docs/agents', 'ai-context/memory') {
    $scaffoldFiles += @(Get-ChildItem -LiteralPath (Join-Path $hub $folder) -Filter '*.md' -File |
      Where-Object { -not (Test-ProtectedWorkspacePath "$folder/$($_.Name)") -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } |
      ForEach-Object { "$folder/$($_.Name)" })
  }
  foreach ($relativePath in $scaffoldFiles) {
    $destination = Join-Path $scaffold $relativePath
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
    [IO.File]::Copy((Join-Path $hub $relativePath), $destination)
  }

  $outsideScope = Join-Path $scaffold 'server-config.md'
  [IO.File]::WriteAllText($outsideScope, '{{workspace-root}}')
  $lock = [IO.File]::Open($outsideScope, 'Open', 'ReadWrite', 'None')
  try {
    & (Join-Path $PSScriptRoot 'apply-template.ps1') -Root $scaffold
    & pwsh -NoProfile -File (Join-Path $PSScriptRoot 'validate-template.ps1') -Root $scaffold
    if ($LASTEXITCODE -ne 0) { throw 'Applied scaffold failed validation' }
  } finally {
    $lock.Dispose()
  }
  if ([IO.File]::ReadAllText($outsideScope) -cne '{{workspace-root}}') { throw 'The scaffold touched a local config file' }

  $mirror = Join-Path $scaffold '.claude/skills/code-review-workflow/SKILL.md'
  $mirrorText = [IO.File]::ReadAllText($mirror)
  [IO.File]::WriteAllText($mirror, ($mirrorText -replace '\r?\n', "`r`n"))
  & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold -Check
  [IO.File]::AppendAllText($mirror, "`nfixture drift`n")
  Assert-Rejected { & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold -Check } 'Modified or unmanaged'
  Assert-Rejected { & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold } 'Modified or unmanaged'
  [IO.File]::Delete($mirror)
  Assert-Rejected { & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold -Check } 'out of date'
  $py = Get-Command python3, python -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*WindowsApps*' } | Select-Object -First 1
  if ($py) {
    & $py.Source (Join-Path $PSScriptRoot 'sync-claude-skills.py') --root $scaffold
    if ($LASTEXITCODE -ne 0) { throw 'Python skill sync failed' }
    & $py.Source (Join-Path $PSScriptRoot 'sync-claude-skills.py') --root $scaffold --check
    if ($LASTEXITCODE -ne 0) { throw 'Python skill check failed' }
  } else {
    & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold
  }
  & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold -Check

  $link = Join-Path $scaffold '.claude/skills/fixture-linked'
  $linkType = if ($env:OS -eq 'Windows_NT') { 'Junction' } else { 'SymbolicLink' }
  [void](New-Item -ItemType Directory -Path (Join-Path $scaffold '.agents/skills/fixture-linked'))
  [IO.File]::WriteAllText((Join-Path $scaffold '.agents/skills/fixture-linked/SKILL.md'), 'Fixture')
  [void](New-Item -ItemType $linkType -Path $link -Target $fixture)
  try {
    Assert-Rejected { & (Join-Path $PSScriptRoot 'sync-claude-skills.ps1') -Root $scaffold } 'Linked workspace path'
    if ($py) {
      & $py.Source (Join-Path $PSScriptRoot 'sync-claude-skills.py') --root $scaffold
      if ($LASTEXITCODE -eq 0) { throw 'Python accepted a linked skill destination' }
    }
    if (Test-Path -LiteralPath (Join-Path $fixture 'SKILL.md')) { throw 'Unexpected file through skill link' }
  } finally {
    [IO.Directory]::Delete($link)
  }

  $service = Join-Path $fixture 'service'
  [void][IO.Directory]::CreateDirectory($service)
  & git -C $service init --quiet
  if ($LASTEXITCODE -ne 0) { throw 'Could not initialize service fixture' }
  $agents = Join-Path $service 'AGENTS.md'
  [IO.File]::WriteAllText($agents, "Existing service rule.`n")
  $serviceVsCode = Join-Path $service '.vscode/settings.json'
  [void][IO.Directory]::CreateDirectory((Split-Path -Parent $serviceVsCode))
  $jsonc = "{`n // Team preferences`n `"editor.tabSize`": 2,`n}`n"
  [IO.File]::WriteAllText($serviceVsCode, $jsonc)
  $serviceClaude = Join-Path $service '.claude/settings.json'
  [void][IO.Directory]::CreateDirectory((Split-Path -Parent $serviceClaude))
  [IO.File]::WriteAllText($serviceClaude, '{"model":"team-model","permissions":{"allow":["Bash(ls *)"],"deny":["Bash(rm -rf *)"]}}')

  $fixtureScripts = [IO.Directory]::CreateDirectory((Join-Path $scaffold 'scripts')).FullName
  foreach ($name in 'sync-service-context.ps1', 'workspace-files.ps1') {
    [IO.File]::Copy((Join-Path $PSScriptRoot $name), (Join-Path $fixtureScripts $name))
  }
  $sync = Join-Path $fixtureScripts 'sync-service-context.ps1'
  $protectedNote = Join-Path $scaffold 'ai-context/memory/secrets.fixture.md'
  [IO.File]::WriteAllText($protectedNote, "---`nservice: workspace`n---`n")
  $lock = [IO.File]::Open($protectedNote, 'Open', 'ReadWrite', 'None')
  try {
    if (@(Get-ServiceMemoryPaths $scaffold 'orders') -contains 'ai-context/memory/secrets.fixture.md') {
      throw 'Protected fixture selected for sync'
    }
  } finally { $lock.Dispose() }
  $config = Get-Content -LiteralPath (Join-Path $hub 'template.config.json') -Raw -Encoding UTF8 | ConvertFrom-Json
  $serviceKey = $config.services[0].key
  $selection = @{
    TargetRoot = $service
    ServiceKey = $serviceKey
    ContextFile = @('docs/glossary.md')
  }
  Assert-Rejected { & $sync @selection -Check } 'missing or out of date'
  & $sync @selection
  & $sync @selection -Check

  $content = [IO.File]::ReadAllText($agents)
  foreach ($expected in 'Existing service rule.', "Service key: $serviceKey.", 'SHA-256', 'code-quality-gates', 'agent-discovery-stops-at-repo-root.md') {
    if (-not $content.Contains($expected)) { throw "Service instructions are missing: $expected" }
  }
  $copilotService = [IO.File]::ReadAllText((Join-Path $service '.github/copilot-instructions.md'))
  if (-not $copilotService.Contains('DB READ-ONLY')) { throw 'Service Copilot instructions are missing portable service rules' }
  if ([IO.File]::ReadAllText($serviceVsCode) -cne $jsonc) { throw 'Modified service JSONC settings' }
  $claudeService = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($serviceClaude))
  if ($claudeService.model -cne 'team-model' -or @($claudeService.permissions.allow) -cnotcontains 'Bash(ls *)') { throw 'Service Claude settings lost existing keys' }
  foreach ($rule in 'Bash(rm -rf *)', 'Bash(git push *)', 'PowerShell(git push *)') {
    if (@($claudeService.permissions.deny) -cnotcontains $rule) { throw "Service Claude deny is missing: $rule" }
  }

  $contextPath = Join-Path $service 'ai-context/shared/docs/glossary.md'
  if ((Get-FileHash -LiteralPath $contextPath).Hash -ne (Get-FileHash -LiteralPath (Join-Path $scaffold 'docs/glossary.md')).Hash) {
    throw 'Service context did not match the source'
  }
  $autoMemPath = Join-Path $service 'ai-context/shared/ai-context/memory/agent-discovery-stops-at-repo-root.md'
  if (-not (Test-Path -LiteralPath $autoMemPath)) { throw 'Auto-synced workspace memory missing in service' }

  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile 'docs/../server-config.md' } 'Context file must be'
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile 'docs/missing.md' } 'missing.md'
  & $sync -TargetRoot $service -ServiceKey $serviceKey -Check

  $notePath = Join-Path $scaffold 'ai-context/memory/agent-discovery-stops-at-repo-root.md'
  $note = [IO.File]::ReadAllText($notePath)
  [IO.File]::WriteAllText($notePath, ($note -replace '(?m)^service: workspace', 'service: unrelated'))
  & $sync -TargetRoot $service -ServiceKey $serviceKey
  if (Test-Path -LiteralPath $autoMemPath) { throw 'Out-of-scope memory remained after retagging' }
  [IO.File]::WriteAllText($notePath, $note)
  & $sync -TargetRoot $service -ServiceKey $serviceKey

  $contextText = [IO.File]::ReadAllText($contextPath)
  [IO.File]::AppendAllText($contextPath, "`nlocal service edit`n")
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @() } 'Modified or unmanaged'
  [IO.File]::WriteAllText($contextPath, $contextText)
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @()
  & $sync -TargetRoot $service -ServiceKey $serviceKey -Check
  if (Test-Path -LiteralPath $contextPath) { throw 'Removed manual context remains in the service' }
  if (-not (Test-Path -LiteralPath $autoMemPath)) { throw 'Workspace memory should remain unless -NoServiceMemory is passed' }

  & $sync -TargetRoot $service -ServiceKey $serviceKey -NoServiceMemory
  & $sync -TargetRoot $service -ServiceKey $serviceKey -NoServiceMemory -Check
  if (Test-Path -LiteralPath $autoMemPath) { throw 'Auto-synced memory remained after -NoServiceMemory' }
  $pin = 'ai-context/memory/agent-discovery-stops-at-repo-root.md'
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @($pin) -NoServiceMemory
  & $sync -TargetRoot $service -ServiceKey $serviceKey -NoServiceMemory -Check
  if (-not (Test-Path -LiteralPath $autoMemPath)) { throw 'Explicit memory selection was lost' }
} finally {
  if (Test-Path -LiteralPath $fixture) {
    $resolved = (Resolve-Path -LiteralPath $fixture).ProviderPath
    if ($resolved -ne $fixture -or (Split-Path -Parent $resolved).TrimEnd('\', '/') -ne $scratch.TrimEnd('\', '/')) {
      throw "Unexpected fixture path: $resolved"
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
  }
}
Write-Host 'Template smoke checks passed.'
