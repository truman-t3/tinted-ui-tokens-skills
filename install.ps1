<#
.SYNOPSIS
  tinted-ui-tokens-skills - one-command installer (Windows PowerShell 5.1+).

.EXAMPLE
  .\install.ps1
      Install to $HOME\.workbuddy\skills\tinted-ui-tokens-skills

.EXAMPLE
  .\install.ps1 -Agent cursor
      Also wire the Cursor rule into the current project.

.EXAMPLE
  .\install.ps1 -Dest C:\skills\tinted -Force
      Custom install location, replacing an existing install.

.EXAMPLE
  .\install.ps1 -List
      Show supported agent names.
#>
[CmdletBinding()]
param(
  [string]$Agent = '',
  [string]$Dest = '',
  [switch]$Force,
  [switch]$List
)

$ErrorActionPreference = 'Stop'

$SkillName = 'tinted-ui-tokens-skills'
$RepoUrl   = 'https://github.com/truman-t3/tinted-ui-tokens-skills'
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Dest) { $Dest = Join-Path $HOME '.workbuddy\skills\tinted-ui-tokens-skills' }

# agent -> (source rule file, destination relative path)
$AgentMap = @{
  'cursor'      = @('agents\cursor\tinted-ui-tokens-skills.mdc', '.cursor\rules\tinted-ui-tokens-skills.mdc')
  'codex'       = @('agents\codex\AGENTS.md',                    'AGENTS.md')
  'cline'       = @('agents\cline\.clinerules',                  '.cline\rules\tinted-ui-tokens-skills')
  'aider'       = @('agents\aider\CONVENTIONS.md',                'CONVENTIONS.md')
  'windsurf'    = @('agents\windsurf\.windsurfrules',             '.windsurfrules')
  'copilot'     = @('agents\copilot\copilot-instructions.md',     '.github\copilot-instructions.md')
  'gemini-cli'  = @('agents\gemini-cli\GEMINI.md',                 'GEMINI.md')
  'kiro'        = @('agents\kiro\tinted-ui-tokens.md',            '.kiro\steering\tinted-ui-tokens.md')
  'roocode'     = @('agents\roocode\tinted-ui-tokens.md',         '.roo\rules\tinted-ui-tokens.md')
  'kilocode'    = @('agents\kilocode\tinted-ui-tokens.md',        '.roo\rules\tinted-ui-tokens.md')
  'trae'        = @('agents\trae\tinted-ui-tokens.md',            '.trae\rules\tinted-ui-tokens.md')
  'codebuddy'   = @('agents\codebuddy\tinted-ui-tokens.md',       '.codebuddy\rules\tinted-ui-tokens.md')
  'augment'     = @('agents\augment\tinted-ui-tokens.md',         '.augment\rules\tinted-ui-tokens.md')
  'workbuddy'   = @('', '')
  'claude-code' = @('', '')
}

if ($List) {
  $AgentMap.Keys | Sort-Object
  exit 0
}

if ($Agent -and -not $AgentMap.ContainsKey($Agent)) {
  throw "unknown agent '$Agent' (see -List)"
}

# --- resolve source ------------------------------------------------------------
$Cloned = $false
if ((Test-Path (Join-Path $ScriptDir 'SKILL.md')) -and
    (Test-Path (Join-Path $ScriptDir 'scripts\generate_tokens.py'))) {
  $Src = $ScriptDir
} else {
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'git not found (needed to clone when running outside the repo)'
  }
  $Tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("tinted-install-" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $Tmp -Force | Out-Null
  Write-Host "Cloning $RepoUrl ..."
  & git clone --depth 1 $RepoUrl (Join-Path $Tmp $SkillName) | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "clone failed: $RepoUrl" }
  $Src = Join-Path $Tmp $SkillName
  $Cloned = $true
}

# --- install -------------------------------------------------------------------
Write-Host "Installing $SkillName"

if (Test-Path $Dest) {
  if ($Force) {
    $full = [System.IO.Path]::GetFullPath($Dest).TrimEnd('\')
    $homeFull = [System.IO.Path]::GetFullPath($HOME).TrimEnd('\')
    if ($full -eq $homeFull -or $full -eq (Split-Path -Qualifier $full)) {
      throw "refusing unsafe -Force target: $Dest"
    }
    Remove-Item -LiteralPath $Dest -Recurse -Force
    Write-Host '  replaced existing install'
  } else {
    throw "$Dest already exists - pass -Force to replace it"
  }
}

New-Item -ItemType Directory -Path $Dest -Force | Out-Null

# Copy payload, excluding VCS and Python caches.
Get-ChildItem -LiteralPath $Src -Force | Where-Object {
  $_.Name -ne '.git'
} | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination $Dest -Recurse -Force
}
Get-ChildItem -LiteralPath $Dest -Recurse -Directory -Filter '__pycache__' -ErrorAction SilentlyContinue |
  ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }

Write-Host "  installed -> $Dest"

# --- optional agent rule -------------------------------------------------------
if ($Agent -and $Agent -ne 'workbuddy') {
  $relSrc = $AgentMap[$Agent][0]
  $relDst = $AgentMap[$Agent][1]
  if ($relSrc) {
    $target = Join-Path (Get-Location).Path $relDst
    if ((Test-Path $target) -and -not $Force) {
      Write-Host "  SKIPPED $relDst (already exists; use -Force to overwrite)"
    } else {
      $parent = Split-Path -Parent $target
      if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
      Copy-Item -LiteralPath (Join-Path $Dest $relSrc) -Destination $target -Force
      Write-Host "  rule -> $relDst"
    }
  } else {
    Write-Host "  no rule file needed for $Agent (SKILL.md is picked up automatically)"
  }
}

if ($Cloned) { Remove-Item -LiteralPath (Split-Path -Parent $Src) -Recurse -Force }

# --- verify --------------------------------------------------------------------
if (-not (Test-Path (Join-Path $Dest 'SKILL.md'))) { throw 'install verification failed: SKILL.md missing' }
if (-not (Test-Path (Join-Path $Dest 'scripts\generate_tokens.py'))) { throw 'install verification failed: generator missing' }

$version = ((Select-String -LiteralPath (Join-Path $Dest 'SKILL.md') -Pattern '^version:\s*(\S+)' |
  Select-Object -First 1).Matches[0].Groups[1].Value)
Write-Host ""
Write-Host "Done. $SkillName v$version installed."
Write-Host "Try it:  python $Dest\scripts\generate_tokens.py --brand ""#2563EB"""
