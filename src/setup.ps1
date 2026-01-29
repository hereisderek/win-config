<#
.SYNOPSIS
    Main Orchestrator for Windows Configuration.
#>

param(
    [string]$ConfigFile = "$PSScriptRoot\..\config.yaml",
    [string[]]$Roles = @("common"), # Default role
    [switch]$Interactive,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

# Helper to import all modules
$ModulePath = Join-Path $PSScriptRoot "modules"
Get-ChildItem "$ModulePath\*.psm1" | ForEach-Object { Import-Module $_.FullName -Force }

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   WINDOWS CONFIGURATION ORCHESTRATOR     " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

# 1. Load Configuration
if (-not (Test-Path $ConfigFile)) {
    Throw "Configuration file not found at $ConfigFile"
}

Write-Host "[*] Loading configuration from $ConfigFile..."
# Install powershell-yaml if missing
if (-not (Get-Module -ListAvailable powershell-yaml)) {
    Write-Host "[*] Installing powershell-yaml module..."
    Install-Module powershell-yaml -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber
}
Import-Module powershell-yaml

$Config = Get-Content -Raw $ConfigFile | ConvertFrom-Yaml

# 2. Resolve Roles
Write-Host "[*] Resolving roles: $($Roles -join ', ')"
$Resolution = Invoke-RoleResolution -Config $Config -SelectedRoles $Roles

$FinalApps = $Resolution.Apps
$FinalSettings = $Resolution.Settings
$FinalTasks = $Resolution.Tasks

Write-Host "   [+] Found $($FinalApps.Count) apps, $($FinalSettings.Count) settings, $($FinalTasks.Count) tasks." -ForegroundColor Gray

# 3. System Tweaks (Early Stage)
if ($FinalSettings.Count -gt 0) {
    Write-Host "`n[*] Applying System Tweaks..."
    Invoke-SystemTweaks -Config $Config -Tweaks $FinalSettings -DryRun $DryRun
}

# 4. App Installation
if ($FinalApps.Count -gt 0) {
    Write-Host "`n[*] Installing Applications..."
    Invoke-AppInstall -Apps $FinalApps -Overrides $Config.apps_config -GlobalSettings $Config.paths -DryRun $DryRun
}

# 5. Specialized Tasks
if ($FinalTasks.Count -gt 0) {
    Write-Host "`n[*] Running Specialized Tasks..."
    foreach ($task in $FinalTasks) {
        $TaskFunction = "Invoke-Task-$task"
        if (Get-Command $TaskFunction -ErrorAction SilentlyContinue) {
            Write-Host "   [>] Executing $task..."
            & $TaskFunction -Config $Config -DryRun $DryRun
        } else {
            Write-Warning "   [!] Task handler '$TaskFunction' not implemented."
        }
    }
}

Write-Host "`n[+] Configuration Complete!" -ForegroundColor Green