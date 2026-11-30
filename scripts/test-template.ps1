# Exercise the scaffold and a separate Git root without touching real service repositories.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'workspace-files.ps1')
$hub = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
# Child validator runs on the same host so a PS 5.1-only machine needs no pwsh.
$selfShell = (Get-Process -Id $PID).Path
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
  $scaffoldFiles += @('template.config.json', 'README.md', '.gitignore', '.gitattributes', '.vscode/settings.json', '.claude/settings.json', '.agents/skills/README.md',
    'ai-context/working/issues-open.md', 'ai-context/working/sprint-current.md')
  foreach ($skill in (Get-SharedSkillFiles $hub)) {
    $scaffoldFiles += ".agents/skills/$($skill.RelativePath)"
    $scaffoldFiles += ".claude/skills/$($skill.RelativePath)"
  }
  $scaffoldFiles += '.claude/skills/.shared-skills.json'
  foreach ($folder in 'docs/agents', 'docs/decisions', 'ai-context/memory') {
    $scaffoldFiles += @(Get-ChildItem -LiteralPath (Join-Path $hub $folder) -Filter '*.md' -File |
      Where-Object { -not (Test-ProtectedWorkspacePath "$folder/$($_.Name)") -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } |
      ForEach-Object { "$folder/$($_.Name)" })
  }
  foreach ($relativePath in ($scaffoldFiles | Sort-Object -Unique)) {
    $destination = Join-Path $scaffold $relativePath
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
    [IO.File]::Copy((Join-Path $hub $relativePath), $destination)
  }

  $outsideScope = Join-Path $scaffold 'server-config.md'
  [IO.File]::WriteAllText($outsideScope, '{{workspace-root}}')
  $lock = [IO.File]::Open($outsideScope, 'Open', 'ReadWrite', 'None')
  try {
    & (Join-Path $PSScriptRoot 'apply-template.ps1') -Root $scaffold
    & $selfShell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'validate-template.ps1') -Root $scaffold
    if ($LASTEXITCODE -ne 0) { throw 'Applied scaffold failed validation' }
  } finally {
    $lock.Dispose()
  }
  if ([IO.File]::ReadAllText($outsideScope) -cne '{{workspace-root}}') { throw 'The scaffold touched a local config file' }

  $memoryIndex = Join-Path $scaffold 'ai-context/memory/README.md'
  $memoryIndexText = [IO.File]::ReadAllText($memoryIndex)
  $sample = [regex]::Match($memoryIndexText, '(?s)```markdown\r?\n(.*?)\r?\n```').Groups[1].Value
  if (-not $sample) { throw 'Memory format example is missing' }
  $samplePath = Join-Path $scaffold 'ai-context/memory/fixture-note.md'
  [IO.File]::WriteAllText($samplePath, $sample.Replace('YYYY-MM-DD', '2026-01-01'))
  [IO.File]::AppendAllText($memoryIndex, "`n- [fixture-note.md](fixture-note.md)`n")
  & $selfShell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'validate-template.ps1') -Root $scaffold
  if ($LASTEXITCODE -ne 0) { throw 'Memory format example failed validation' }
  [IO.File]::Delete($samplePath)
  [IO.File]::WriteAllText($memoryIndex, $memoryIndexText)

  $copilotHub = Join-Path $scaffold '.github/copilot-instructions.md'
  $copilotOrig = [IO.File]::ReadAllText($copilotHub)
  $stampFile = Join-Path $scaffold '.template-version'
  [IO.File]::WriteAllText($stampFile, "custom-stamp`n")
  [IO.File]::WriteAllText($copilotHub, ($copilotOrig -replace 'DB READ-ONLY', 'DRIFT'))
  & (Join-Path $PSScriptRoot 'apply-template.ps1') -Root $scaffold -SyncRulesOnly
  if ([IO.File]::ReadAllText($copilotHub) -cne $copilotOrig) { throw '-SyncRulesOnly did not restore copilot service rules' }
  if ([IO.File]::ReadAllText($stampFile) -cne "custom-stamp`n") { throw '-SyncRulesOnly modified .template-version' }
  $serverExample = Join-Path $scaffold 'server-config.example.md'
  $savedExample = Join-Path $fixture 'server-config.example.md'
  [IO.File]::Move($serverExample, $savedExample)
  [IO.File]::WriteAllText($copilotHub, ($copilotOrig -replace 'DB READ-ONLY', 'DRIFT'))
  & (Join-Path $PSScriptRoot 'apply-template.ps1') -Root $scaffold -SyncRulesOnly
  if ([IO.File]::ReadAllText($copilotHub) -cne $copilotOrig) { throw '-SyncRulesOnly depended on unrelated scaffold files' }
  [IO.File]::Move($savedExample, $serverExample)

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
  foreach ($name in 'sync-service-context.ps1', 'workspace-files.ps1', 'snapshot-links.ps1', 'check-service-context.ps1') {
    [IO.File]::Copy((Join-Path $PSScriptRoot $name), (Join-Path $fixtureScripts $name))
  }
  $sync = Join-Path $fixtureScripts 'sync-service-context.ps1'
  $config = Get-Content -LiteralPath (Join-Path $hub 'template.config.json') -Raw -Encoding UTF8 | ConvertFrom-Json
  $serviceKey = $config.services[0].key
  $hubClaude = Join-Path $scaffold '.claude/settings.json'
  $validSettings = [IO.File]::ReadAllText($hubClaude)
  $adr = Get-ChildItem -LiteralPath (Join-Path $scaffold 'docs/decisions') -Filter '0001-*.md' -File | Select-Object -First 1
  $savedAdr = Join-Path $fixture $adr.Name
  [IO.File]::Move($adr.FullName, $savedAdr)
  [IO.File]::Delete($hubClaude)
  $skillPath = Join-Path $scaffold '.agents/skills/code-review-workflow/SKILL.md'
  $skillText = [IO.File]::ReadAllText($skillPath)
  [IO.File]::WriteAllText($skillPath, ($skillText -replace '(?m)^description:[^\r\n]*', "description: >- # folded YAML`n  Fixture"))
  $report = & $selfShell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'validate-template.ps1') -Root $scaffold | Out-String
  [IO.File]::WriteAllText($skillPath, $skillText)
  if ($report -notmatch '\[skill-description\] code-review-workflow/SKILL\.md') { throw 'Validator accepted a folded skill description with a comment' }
  if ($LASTEXITCODE -eq 0 -or $report -notmatch '\[claude-settings\]' -or $report -notmatch ([regex]::Escape($adr.Name))) {
    throw 'Validator missed missing Claude settings or a broken ADR link'
  }
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey } 'Missing hub .claude/settings.json'
  [IO.File]::Move($savedAdr, $adr.FullName)
  $hubSettings = ConvertFrom-Json -InputObject $validSettings
  $hubSettings.permissions.deny = @($hubSettings.permissions.deny | Where-Object { $_ -cne 'PowerShell(git push *)' })
  [IO.File]::WriteAllText($hubClaude, ($hubSettings | ConvertTo-Json -Depth 4))
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey } 'Missing hub deny rule'
  [IO.File]::WriteAllText($hubClaude, $validSettings)
  $protectedNote = Join-Path $scaffold 'ai-context/memory/secrets.fixture.md'
  [IO.File]::WriteAllText($protectedNote, "---`nservice: workspace`n---`n")
  $lock = [IO.File]::Open($protectedNote, 'Open', 'ReadWrite', 'None')
  try {
    if (@(Get-ServiceMemoryPaths $scaffold 'orders') -contains 'ai-context/memory/secrets.fixture.md') {
      throw 'Protected fixture selected for sync'
    }
  } finally { $lock.Dispose() }
  $selection = @{
    TargetRoot = $service
    ServiceKey = $serviceKey
    ContextFile = @('docs/glossary.md')
  }
  Assert-Rejected { & $sync @selection -Check } 'missing or out of date'
  & $sync @selection
  & $sync @selection -Check

  $content = [IO.File]::ReadAllText($agents)
  foreach ($expected in 'Existing service rule.', "Service key: $serviceKey.", 'SHA-256', 'code-quality-gates', 'memory-candidate', 'agent-discovery-stops-at-repo-root.md') {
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
  $claudeRaw = [IO.File]::ReadAllText($serviceClaude)
  if ($claudeRaw.Contains("`r`n")) { throw 'Service .claude/settings.json should use LF line endings' }
  [IO.File]::WriteAllText($serviceClaude, "{`"permissions`": null}`n")
  & $sync @selection
  $claudeNullPerm = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($serviceClaude))
  if (@($claudeNullPerm.permissions.deny) -cnotcontains 'Bash(git push *)') { throw 'Service Claude settings with null permissions did not merge deny rules' }
  [IO.File]::WriteAllText($serviceClaude, $claudeRaw)

  $contextPath = Join-Path $service 'ai-context/shared/docs/glossary.md'
  if ((Get-FileHash -LiteralPath $contextPath).Hash -ne (Get-FileHash -LiteralPath (Join-Path $scaffold 'docs/glossary.md')).Hash) {
    throw 'Service context did not match the source'
  }
  $autoMemPath = Join-Path $service 'ai-context/shared/ai-context/memory/agent-discovery-stops-at-repo-root.md'
  if (-not (Test-Path -LiteralPath $autoMemPath)) { throw 'Auto-synced workspace memory missing in service' }

  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile 'docs/../server-config.md' } 'Context file must be'
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile 'server-config.md' } 'Context file must be'
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile 'ai-context/working/other.md' } 'Context file must be'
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
  & $sync -TargetRoot $service -ServiceKey $serviceKey -Check
  & $sync -TargetRoot $service -ServiceKey $serviceKey
  if (Test-Path -LiteralPath $autoMemPath) { throw 'Auto-synced memory remained after -NoServiceMemory' }
  $pin = 'ai-context/memory/agent-discovery-stops-at-repo-root.md'
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @($pin)
  & $sync -TargetRoot $service -ServiceKey $serviceKey -NoServiceMemory -Check
  if (-not (Test-Path -LiteralPath $autoMemPath)) { throw 'Explicit memory selection was lost' }
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @() -NoServiceMemory:$false
  & $sync -TargetRoot $service -ServiceKey $serviceKey -Check
  if (-not (Test-Path -LiteralPath $autoMemPath)) { throw 'Automatic memory was not restored' }

  $linkDoc = Join-Path $scaffold 'docs/link-fixture.md'
  [IO.File]::WriteAllText($linkDoc, "[missing](missing-fixture.md#section)`n[external](https://example.com)`n[self](#section)`n``[example](not-a-link.md)```n``````text`r`n[fenced](fenced-not-a-link.md)`r`n```````r`n")
  $linkWarnings = @()
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @('docs/link-fixture.md') -NoServiceMemory -WarningVariable linkWarnings
  if (-not ($linkWarnings | Where-Object { "$_" -like '*link-fixture.md -> missing-fixture.md#section*' })) {
    throw 'Missing snapshot link was not reported'
  }
  if ($linkWarnings | Where-Object { "$_" -like '*not-a-link.md*' }) { throw 'Code was treated as a snapshot link' }
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -Check } 'Snapshot links are missing'
  $linkedDoc = Join-Path $scaffold 'docs/missing-fixture.md'
  [IO.File]::WriteAllText($linkedDoc, "# Section`n")
  $linkWarnings = @()
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @('docs/link-fixture.md', 'docs/missing-fixture.md') -WarningVariable linkWarnings
  if ($linkWarnings | Where-Object { "$_" -like '*link-fixture.md ->*' }) { throw 'Selected snapshot link was reported missing' }
  & $sync -TargetRoot $service -ServiceKey $serviceKey -Check
  $linkText = [IO.File]::ReadAllText($linkDoc)
  [IO.File]::WriteAllText($linkDoc, $linkText.Replace('missing-fixture.md', 'Missing-fixture.md'))
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -Check } 'Snapshot links are missing'
  [IO.File]::WriteAllText($linkDoc, $linkText)

  $projectContext = @(
    'ai-context/project-context.md', 'ai-context/working/issues-open.md', 'ai-context/working/sprint-current.md',
    'server-config.example.md', 'docs/INDEX.md', 'docs/services-registry.md', 'docs/glossary.md',
    'docs/agents/service-context.md', 'docs/agents/tool-compatibility.md', 'docs/api-contracts/README.md',
    'docs/architecture/README.md', 'docs/business/README.md', 'docs/data-models/README.md',
    'docs/decisions/README.md', 'docs/deployment/README.md', 'docs/diagrams/README.md', 'docs/security/README.md'
  ) + @($scaffoldFiles | Where-Object { $_ -clike 'ai-context/memory/*.md' -or $_ -cmatch '^docs/decisions/[0-9]{4}-.+\.md$' })
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @('ai-context/project-context.md') -NoServiceMemory
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -Check } 'Snapshot links are missing'
  foreach ($relativePath in 'ai-context/working/issues-open.md', 'ai-context/working/sprint-current.md', 'server-config.example.md') {
    if (Test-Path -LiteralPath (Join-Path $service "ai-context/shared/$relativePath")) { throw "Unselected file was copied: $relativePath" }
  }
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile $projectContext
  & $sync -TargetRoot $service -ServiceKey $serviceKey -Check
  $exampleSource = Join-Path $scaffold 'server-config.example.md'
  $exampleText = [IO.File]::ReadAllText($exampleSource)
  [IO.File]::AppendAllText($exampleSource, "`n[missing](docs/missing-root-link.md)`n")
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -Check } 'Snapshot links are missing'
  [IO.File]::WriteAllText($exampleSource, $exampleText)
  foreach ($relativePath in 'ai-context/working/issues-open.md', 'ai-context/working/sprint-current.md', 'server-config.example.md') {
    $snapshotPath = Join-Path $service "ai-context/shared/$relativePath"
    if ((Get-FileHash -LiteralPath $snapshotPath).Hash -ne (Get-FileHash -LiteralPath (Join-Path $scaffold $relativePath)).Hash) {
      throw "Snapshot did not match the source: $relativePath"
    }
  }

  $fixtureConfigPath = Join-Path $scaffold 'template.config.json'
  $fixtureConfig = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($fixtureConfigPath))
  $fixtureConfig.services = @($fixtureConfig.services | Where-Object { $_.key -ceq $serviceKey })
  $fixtureConfig.services[0].repo = $service
  [IO.File]::WriteAllText($fixtureConfigPath, ($fixtureConfig | ConvertTo-Json -Depth 20))
  $checkServices = Join-Path $fixtureScripts 'check-service-context.ps1'
  & $checkServices
  $workingSnapshot = Join-Path $service 'ai-context/shared/ai-context/working/sprint-current.md'
  $workingText = [IO.File]::ReadAllText($workingSnapshot)
  [IO.File]::AppendAllText($workingSnapshot, "`nlocal service edit`n")
  Assert-Rejected { & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @() } 'Modified or unmanaged'
  [IO.File]::WriteAllText($workingSnapshot, $workingText)
  & $sync -TargetRoot $service -ServiceKey $serviceKey -ContextFile @('docs/link-fixture.md', 'docs/missing-fixture.md')
  foreach ($relativePath in 'ai-context/working/issues-open.md', 'ai-context/working/sprint-current.md', 'server-config.example.md') {
    if (Test-Path -LiteralPath (Join-Path $service "ai-context/shared/$relativePath")) { throw "Deselected file remains: $relativePath" }
  }
  & $checkServices
  Assert-Rejected { & $checkServices -ServiceKey 'unknown-service' } 'Unknown service key'
  $targetSkill = Join-Path $service '.agents/skills/code-review-workflow/SKILL.md'
  $targetSkillText = [IO.File]::ReadAllText($targetSkill)
  [IO.File]::AppendAllText($targetSkill, "`ndrift`n")
  Assert-Rejected { & $checkServices } 'Service context check failed'
  [IO.File]::WriteAllText($targetSkill, $targetSkillText)
  $fixtureConfig.services = @($fixtureConfig.services[0], [pscustomobject]@{
    key = 'missing-service'
    repo = (Join-Path $fixture 'missing-service')
  })
  [IO.File]::WriteAllText($fixtureConfigPath, ($fixtureConfig | ConvertTo-Json -Depth 20))
  & $checkServices -ServiceKey $serviceKey
  Assert-Rejected { & $checkServices } 'Service context check failed'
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
