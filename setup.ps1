<#
.SYNOPSIS
    Main Orchestrator for Windows Configuration.
#>
param(
    [string[]]$Roles = @(),
    [switch]$Interactive
)

# ---------------------------------------------------------
# 0. Setup Environment
# ---------------------------------------------------------
$ScriptRoot = $PSScriptRoot
$ModulePath = Join-Path $ScriptRoot "modules"
$ConfigFile = Join-Path $ScriptRoot "config.yaml"

# Load Modules
Get-ChildItem "$ModulePath\*.psm1" | ForEach-Object {
    Write-Host " [Init] Loading Module: $($_.Name)" -ForegroundColor Gray
    Import-Module $_.FullName -Force
}

# Load Config
if (-not (Test-Path $ConfigFile)) {
    Write-Error "Configuration file not found at $ConfigFile"
    exit 1
}
# Requires 'powershell-yaml' or simple parsing. 
# For 1st party dependency avoidance, we'll use a simple parser helper if module is missing, 
# but best practice is to install the module.
if (-not (Get-Module -ListAvailable powershell-yaml)) {
    Write-Host " [Init] Installing yaml parser..." -ForegroundColor Gray
    Install-Module powershell-yaml -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber
}
Import-Module powershell-yaml
$Config = Get-Content -Path $ConfigFile -Raw | ConvertFrom-Yaml

# ---------------------------------------------------------
# 1. Role Selection
# ---------------------------------------------------------
if ($Roles.Count -eq 0 -or $Interactive) {
    Write-Host "`nAvailable Roles:" -ForegroundColor Cyan
    $Config.roles.Keys | ForEach-Object { Write-Host " - $_" }
    
    $input = Read-Host "`nEnter roles to apply (comma separated, e.g. 'common,gaming')"
    if (-not [string]::IsNullOrWhiteSpace($input)) {
        $Roles = $input -split "," | ForEach-Object { $_.Trim() }
    }
}

Write-Host " [Plan] Selected Roles: $($Roles -join ', ')" -ForegroundColor Green

# ---------------------------------------------------------
# 2. Resolve Configuration (Role Manager)
# ---------------------------------------------------------
$ResolvedPlan = Invoke-RoleResolution -Config $Config -SelectedRoles $Roles

# ---------------------------------------------------------
# 3. System Prep & Tweaks
# ---------------------------------------------------------
Write-Host "`n=== Phase 1: System Configuration ===" -ForegroundColor Magenta
Invoke-SystemTweaks -Settings $ResolvedPlan.settings -Config $Config

# ---------------------------------------------------------
# 4. App Installation
# ---------------------------------------------------------
Write-Host "`n=== Phase 2: Application Installation ===" -ForegroundColor Magenta
Invoke-AppInstall -Apps $ResolvedPlan.apps -Config $Config

# ---------------------------------------------------------
# 5. Finalize
# ---------------------------------------------------------
Write-Host "`n=== Configuration Complete! ===" -ForegroundColor Green
Write-Host "A restart is recommended to ensure all changes take effect."
