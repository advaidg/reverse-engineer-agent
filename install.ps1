# reverse-engineer-agent installer (Windows / PowerShell)
# Usage:
#   iwr -useb https://raw.githubusercontent.com/advaidg/reverse-engineer-agent/main/install.ps1 | iex
#   .\install.ps1                       # interactive
#   .\install.ps1 -ClaudeGlobal
#   .\install.ps1 -CopilotGlobal
#   .\install.ps1 -All
#   .\install.ps1 -Project C:\path\to\repo

[CmdletBinding(DefaultParameterSetName = 'Interactive')]
param(
    [Parameter(ParameterSetName = 'ClaudeGlobal')]  [switch] $ClaudeGlobal,
    [Parameter(ParameterSetName = 'CopilotGlobal')] [switch] $CopilotGlobal,
    [Parameter(ParameterSetName = 'All')]           [switch] $All,
    [Parameter(ParameterSetName = 'Project')]       [string] $Project
)

$ErrorActionPreference = 'Stop'

$RepoTarball = 'https://github.com/advaidg/reverse-engineer-agent/archive/refs/heads/main.tar.gz'
$Agents = @(
    'reverse-engineer.md',
    'cartographer.md',
    'architect.md',
    'data-modeler.md',
    'api-inspector.md',
    'behavior-tracer.md',
    'security-auditor.md',
    'infra-scout.md',
    'history-archaeologist.md',
    'documentation-synthesizer.md'
)

function Write-Info($m) { Write-Host "i  $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "v  $m" -ForegroundColor Green }
function Write-Warn2($m) { Write-Host "!  $m" -ForegroundColor Yellow }
function Write-ErrLine($m) { Write-Host "x  $m" -ForegroundColor Red }

# Resolve source dir
$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$LocalSource = Join-Path $ScriptDir '.claude\agents'

if (Test-Path $LocalSource) {
    $SourceDir = $LocalSource
    Write-Info "Installing from local checkout: $SourceDir"
} else {
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("reverse-engineer-agent-" + [System.Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    Write-Info 'Downloading reverse-engineer-agent...'

    $tarball = Join-Path $tmp 'src.tar.gz'
    Invoke-WebRequest -Uri $RepoTarball -OutFile $tarball -UseBasicParsing

    # tar.exe ships in Windows 10 1803+ and Windows 11
    & tar.exe -xzf $tarball -C $tmp
    if ($LASTEXITCODE -ne 0) {
        Write-ErrLine 'tar extraction failed. tar.exe is required (built in to Windows 10 1803+).'
        exit 1
    }

    $found = Get-ChildItem -Path $tmp -Recurse -Directory -Filter 'agents' |
             Where-Object { $_.FullName -match '\.claude' } |
             Select-Object -First 1

    if (-not $found) {
        Write-ErrLine 'Could not find .claude/agents in downloaded tarball.'
        exit 1
    }
    $SourceDir = $found.FullName
}

function Copy-Agents([string]$Dest) {
    if (-not (Test-Path $Dest)) {
        New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    }
    foreach ($a in $Agents) {
        $src = Join-Path $SourceDir $a
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination (Join-Path $Dest $a) -Force
        } else {
            Write-Warn2 "Missing $a in source — skipping."
        }
    }
    Write-Ok "Installed $($Agents.Count) agents to $Dest"
}

function Install-ClaudeGlobal {
    Copy-Agents (Join-Path $env:USERPROFILE '.claude\agents')
}

function Install-CopilotGlobal {
    Copy-Agents (Join-Path $env:USERPROFILE '.copilot\agents')
}

function Install-Project([string]$Path) {
    if (-not (Test-Path $Path)) {
        Write-ErrLine "Project directory does not exist: $Path"
        exit 1
    }
    Copy-Agents (Join-Path $Path '.claude\agents')
    Write-Info 'VS Code Copilot and Claude Code in this project will both pick these up.'
}

function Show-NextSteps {
    @"

Next steps
----------
Claude Code:
  cd <target-repo>
  claude --agent reverse-engineer
  > Begin. Target is the current repo. depth=standard

VS Code Copilot:
  Open the Chat panel (Ctrl/Cmd+Alt+I), pick the "reverse-engineer" agent
  from the dropdown, and prompt:
  > Reverse-engineer this repository at depth=standard

Output lands in docs\re\. The deliverable is docs\re\KNOWLEDGE.md.
"@ | Write-Host
}

switch ($PSCmdlet.ParameterSetName) {
    'ClaudeGlobal'  { Install-ClaudeGlobal; Show-NextSteps; return }
    'CopilotGlobal' { Install-CopilotGlobal; Show-NextSteps; return }
    'All'           { Install-ClaudeGlobal; Install-CopilotGlobal; Show-NextSteps; return }
    'Project'       { Install-Project $Project; Show-NextSteps; return }
    default {
        Write-Host 'reverse-engineer-agent installer'
        Write-Host ''
        Write-Host 'Where would you like to install?'
        Write-Host '  1) Claude Code - global    (~/.claude/agents)'
        Write-Host '  2) VS Code Copilot - global (~/.copilot/agents)'
        Write-Host '  3) Both global'
        Write-Host '  4) This or another project (./.claude/agents)'
        Write-Host '  5) Cancel'
        $choice = Read-Host 'Choice [1-5]'
        switch ($choice) {
            '1' { Install-ClaudeGlobal }
            '2' { Install-CopilotGlobal }
            '3' { Install-ClaudeGlobal; Install-CopilotGlobal }
            '4' {
                $p = Read-Host 'Project path [.]'
                if ([string]::IsNullOrWhiteSpace($p)) { $p = '.' }
                Install-Project $p
            }
            '5' { Write-Info 'Cancelled.'; return }
            default { Write-ErrLine 'Invalid choice.'; exit 1 }
        }
        Show-NextSteps
    }
}
