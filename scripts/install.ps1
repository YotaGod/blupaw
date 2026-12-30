[CmdletBinding()]
param(
    [ValidateSet("project", "global")]
    [string]$Scope = "global",

    [ValidateSet("all", "codex", "claude", "antigravity", "cursor", "opencode", "copilot", "agents")]
    [string]$Agent = "all",

    [switch]$DryRun,
    [switch]$Upgrade,
    [switch]$Uninstall,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

$RepoUrl = "https://github.com/YotaGod/blupaw"
$RepoRawBase = "https://raw.githubusercontent.com/YotaGod/blupaw/main"

if ($Help) {
    Write-Output @"
blupaw installer (Windows PowerShell)

Usage:
  install.ps1 [-Scope <project|global>] [-Agent <all|codex|claude|antigravity|cursor|opencode|copilot|agents>] [-DryRun] [-Upgrade] [-Uninstall] [-Help]

Options:
  -Scope      Install into current project or user home (default: global)
  -Agent      Target AI agent directory (default: all)
  -DryRun     Show planned actions without writing files
  -Upgrade    Overwrite existing blupaw skill files
  -Uninstall  Remove installed blupaw skill files and project instructions
  -Help       Show this help message

Repository:
  $RepoUrl
"@
    exit 0
}

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {}

$Files = @(
    "SKILL.md",
    "references/discovery-rules.md",
    "references/web-patterns.md",
    "references/desktop-patterns.md",
    "references/mobile-patterns.md",
    "references/report-template.md",
    "references/ci-workflow-template.yml"
)

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$LocalSkillDir = Join-Path (Split-Path -Parent $ScriptDir) "skills\blupaw"
$UseLocal = Test-Path (Join-Path $LocalSkillDir "SKILL.md")

$Targets = @()
if ($Scope -eq "project") {
    if ($Agent -eq "all" -or $Agent -eq "codex") { $Targets += ".codex\skills\blupaw" }
    if ($Agent -eq "all" -or $Agent -eq "claude") { $Targets += ".claude\skills\blupaw" }
    if ($Agent -eq "all" -or $Agent -eq "antigravity") { $Targets += ".agent\skills\blupaw" }
    if ($Agent -eq "all" -or $Agent -eq "cursor") { $Targets += ".cursor\skills\blupaw" }
    if ($Agent -eq "all" -or $Agent -eq "opencode") { $Targets += ".opencode\skills\blupaw" }
    if ($Agent -eq "all" -or $Agent -eq "copilot") { $Targets += ".github\skills\blupaw" }
    if ($Agent -eq "all" -or $Agent -eq "agents") { $Targets += ".agents\skills\blupaw" }
} else {
    $HomeDir = $env:USERPROFILE
    if ($Agent -eq "all" -or $Agent -eq "codex") { $Targets += (Join-Path $HomeDir ".codex\skills\blupaw") }
    if ($Agent -eq "all" -or $Agent -eq "claude") { $Targets += (Join-Path $HomeDir ".claude\skills\blupaw") }
    if ($Agent -eq "all" -or $Agent -eq "antigravity") { $Targets += (Join-Path $HomeDir ".gemini\antigravity\skills\blupaw") }
    if ($Agent -eq "all" -or $Agent -eq "cursor") { $Targets += (Join-Path $HomeDir ".cursor\skills\blupaw") }
    if ($Agent -eq "all" -or $Agent -eq "opencode") { $Targets += (Join-Path $HomeDir ".config\opencode\skills\blupaw") }
    if ($Agent -eq "all" -or $Agent -eq "copilot") { $Targets += (Join-Path $HomeDir ".copilot\skills\blupaw") }
    if ($Agent -eq "all" -or $Agent -eq "agents") { $Targets += (Join-Path $HomeDir ".agents\skills\blupaw") }
}

if ($Uninstall) {
    foreach ($TargetDir in $Targets) {
        if (Test-Path $TargetDir) {
            if ($DryRun) {
                Write-Output "  [dry-run] remove $TargetDir"
            } else {
                Remove-Item -Path $TargetDir -Recurse -Force
                Write-Output "  [ok] removed $TargetDir"
            }
        }
    }
    if ($Scope -eq "project") {
        $MarkerStart = "<!-- blupaw:start -->"
        $MarkerEnd   = "<!-- blupaw:end -->"
        $Pattern = "(?s)\r?\n?$([regex]::Escape($MarkerStart)).*?$([regex]::Escape($MarkerEnd))\r?\n?"
        foreach ($Instr in @("AGENTS.md", "CLAUDE.md")) {
            if ((Test-Path $Instr) -and ((Get-Content -Raw $Instr) -match [regex]::Escape($MarkerStart))) {
                if ($DryRun) {
                    Write-Output "  [dry-run] remove blupaw block from $Instr"
                } else {
                    $Cleaned = [regex]::Replace((Get-Content -Raw $Instr), $Pattern, "`n").Trim()
                    if ([string]::IsNullOrWhiteSpace($Cleaned)) {
                        Remove-Item -Path $Instr -Force
                    } else {
                        Set-Content -Path $Instr -Value $Cleaned -Encoding UTF8
                    }
                    Write-Output "  [ok] removed blupaw block from $Instr"
                }
            }
        }
    }
    Write-Output "Done ($RepoUrl)."
    exit 0
}

foreach ($TargetDir in $Targets) {
    Write-Output "Installing blupaw -> $TargetDir"

    if ((Test-Path $TargetDir) -and (-not $Upgrade)) {
        Write-Output "  [skip] $TargetDir already exists (use -Upgrade to overwrite)"
        continue
    }

    foreach ($RelFile in $Files) {
        $DestFile = Join-Path $TargetDir ($RelFile -replace "/", "\")
        $DestParent = Split-Path -Parent $DestFile

        if ($DryRun) {
            Write-Output "  [dry-run] write $DestFile"
            continue
        }

        if (-not (Test-Path $DestParent)) {
            New-Item -ItemType Directory -Path $DestParent -Force | Out-Null
        }

        if ($UseLocal) {
            $SrcFile = Join-Path $LocalSkillDir ($RelFile -replace "/", "\")
            Copy-Item -Path $SrcFile -Destination $DestFile -Force
        } else {
            $Url = "$RepoRawBase/skills/blupaw/$RelFile"
            Invoke-WebRequest -Uri $Url -OutFile $DestFile -UseBasicParsing
        }

        Write-Output "  [ok] $DestFile"
    }
}

function Add-BlupawInstructionBlock {
    param([string]$FilePath)

    $MarkerStart = "<!-- blupaw:start -->"
    $Block = @"
<!-- blupaw:start -->
## blupaw — Multi-Platform Evidence-Based UI Testing Skill
- Use the ``blupaw`` skill (``.codex/skills/blupaw/SKILL.md``, ``.claude/skills/blupaw/SKILL.md``, or ``.agent/skills/blupaw/SKILL.md``) when generating or running E2E UI tests for Web (Playwright), Desktop (Electron/Tauri), or Mobile (Maestro/Appium/adb).
- Load only ``discovery-rules.md`` plus the single matching platform reference (``web-patterns.md``, ``desktop-patterns.md``, or ``mobile-patterns.md``), verify selectors from actual source files, and never report unexecuted or failing tests as passing.
<!-- blupaw:end -->
"@

    if ((Test-Path $FilePath) -and ((Get-Content -Raw $FilePath) -match [regex]::Escape($MarkerStart))) {
        Write-Output "  [skip] $FilePath already contains blupaw block"
        return
    }

    if ($DryRun) {
        Write-Output "  [dry-run] append blupaw block to $FilePath"
        return
    }

    if (Test-Path $FilePath) {
        Add-Content -Path $FilePath -Value "`n$Block" -Encoding UTF8
    } else {
        Set-Content -Path $FilePath -Value $Block -Encoding UTF8
    }
    Write-Output "  [ok] updated $FilePath"
}

if ($Scope -eq "project") {
    Write-Output "Updating project agent instruction files..."
    Add-BlupawInstructionBlock -FilePath "AGENTS.md"
    Add-BlupawInstructionBlock -FilePath "CLAUDE.md"
}

Write-Output "Done ($RepoUrl)."
