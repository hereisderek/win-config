<#
.SYNOPSIS
    Bootstrap script for Windows Configuration.
    Usage: Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex (New-Object System.Net.WebClient).DownloadString('https://raw.githubusercontent.com/USERNAME/REPO/main/win-config/bootstrap.ps1')
#>

param (
    [string]$RepoUrl = "https://github.com/USERNAME/REPO.git", # Replace with actual repo
    [string]$Branch = "main"
)

# ---------------------------------------------------------
# 1. Self-Elevation
# ---------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning "Script needs to run as Administrator. Elevating..."
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" $PSBoundParameters" -Verb RunAs
    exit
}

Write-Host " [Initial Setup] Starting Bootstrap..." -ForegroundColor Cyan

# ---------------------------------------------------------
# 2. Prerequisites Check (Git)
# ---------------------------------------------------------
function Test-Command ($command) {
    return (Get-Command $command -ErrorAction SilentlyContinue) -ne $null
}

if (-not (Test-Command "git")) {
    Write-Host " [Pre-req] Git not found. Installing via WinGet..." -ForegroundColor Yellow
    winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements --silent
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to install Git. Please install Git manually and retry."
        return
    }
    # Refresh env vars
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
}

# ---------------------------------------------------------
# 3. Clone/Update Setup Files
# ---------------------------------------------------------
$WorkDir = "$env:TEMP\win-config-setup"
if (Test-Path $WorkDir) {
    Write-Host " [Setup] Cleaning up old temporary files..." -ForegroundColor Gray
    Remove-Item -Path $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host " [Setup] Cloning configuration repository..." -ForegroundColor Cyan
try {
    # If specific repo is passed in session or args, use it.
    # Checks if we can clone
    git clone -b $Branch $RepoUrl $WorkDir
}
catch {
    Write-Error "Failed to clone repository. Check URL and Internet connection."
    exit 1
}

# ---------------------------------------------------------
# 4. Handover to Orchestrator
# ---------------------------------------------------------
$SetupScript = "$WorkDir\win-config\setup.ps1"
if (-not (Test-Path $SetupScript)) {
    # Try root if structure is different
    $SetupScript = "$WorkDir\setup.ps1" 
}

if (Test-Path $SetupScript) {
    Write-Host " [Setup] Launching main orchestrator..." -ForegroundColor Green
    Set-Location -Path (Split-Path $SetupScript)
    & $SetupScript
}
else {
    Write-Error "Could not find setup.ps1 in downloaded files."
    Get-ChildItem $WorkDir -Recurse | Select-Object FullName
}
