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
# We need a YAML parser. PowerShell 7 has native, but for 5.1 compatibility we might need a hack or wrapper.
# For robustness, we'll assume a helper function `ConvertFrom-Yaml` is available in our Utils module 
# OR we do a simple rough parse if we want to avoid dependencies. 
# Ideally, we install powershell-yaml module.
if (-not (Get-Module -ListAvailable powershell-yaml)) {
    Write-Host "[*] Installing powershell-yaml module..."
    Install-Module powershell-yaml -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber
}
Import-Module powershell-yaml

$Config = Get-Content -Raw $ConfigFile | ConvertFrom-Yaml

# 2. Resolve Roles
Write-Host "[*] resolving roles: $($Roles -join ', ')"
$FinalApps = @()
$FinalTasks = @()
$FinalTweaks = @()

foreach ($roleName in $Roles) {
    if ($Config.roles.$roleName) {
        $r = $Config.roles.$roleName
        if ($r.apps) { $FinalApps += $r.apps }
        if ($r.tasks) { $FinalTasks += $r.tasks }
        if ($r.system_tweaks) { 
            # Complex object merging is simpler in loop
            $FinalTweaks += $r.system_tweaks 
        }
        Write-Host "   [+] Added role: $roleName" -ForegroundColor Green
    } else {
        Write-Warning "Role '$roleName' not found in config."
    }
}

$FinalApps = $FinalApps | Select-Object -Unique

# 3. System Tweaks (Early Stage)
Write-Host "`n[*] Applying System Tweaks..."
Invoke-SystemTweaks -Config $Config -Tweaks $FinalTweaks -DryRun $DryRun

# 4. App Installation
Write-Host "`n[*] Installing Applications..."
Invoke-AppInstall -Apps $FinalApps -Overrides $Config.app_overrides -GlobalSettings $Config.settings -DryRun $DryRun

# 5. Specialized Tasks
Write-Host "`n[*] Running Specialized Tasks..."
foreach ($task in $FinalTasks | Select-Object -Unique) {
    $TaskFunction = "Invoke-Task-$task"
    if (Get-Command $TaskFunction -ErrorAction SilentlyContinue) {
        Write-Host "   [>] Executing $task..."
        & $TaskFunction -Config $Config -DryRun $DryRun
    } else {
        Write-Warning "   [!] Task handler '$TaskFunction' not implemented."
    }
}

Write-Host "`n[+] Configuration Complete!" -ForegroundColor Green
