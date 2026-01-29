<#
.SYNOPSIS
    Bootstrap script for Windows Configuration.
    Usage: Set-ExecutionPolicy Bypass -Scope Process -Force; iex (irm 'https://raw.githubusercontent.com/YOUR_USER/win-config/main/bootstrap.ps1')
#>

param (
    [string]$Source = "", # User/Repo (e.g., "myuser/win-config") or URL
    [string]$Branch = "main",
    [switch]$Local
)

# ---------------------------------------------------------
# 1. Self-Elevation
# ---------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning "Script needs to run as Administrator. Elevating..."
    $newProcess = Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" $($PSBoundParameters.Keys | ForEach-Object { "-$_ $($PSBoundParameters[$_])" })" -Verb RunAs -PassThru
    exit
}

Write-Host " [Bootstrap] Starting..." -ForegroundColor Cyan

# ---------------------------------------------------------
# 2. Prerequisites (Git)
# ---------------------------------------------------------
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host " [Pre-req] Git not found. Installing via WinGet..." -ForegroundColor Yellow
    winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements --silent
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to install Git. Please install Git manually and retry."
        exit 1
    }
    # Refresh env vars for current session
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
}

# ---------------------------------------------------------
# 3. Determine Execution Mode
# ---------------------------------------------------------
$LocalSetupPath = Join-Path $PSScriptRoot "src\setup.ps1"

if ($Local -or (Test-Path $LocalSetupPath)) {
    Write-Host " [Bootstrap] Local installation detected." -ForegroundColor Green
    $TargetDir = $PSScriptRoot
} 
else {
    # Remote Execution
    $WorkDir = "$env:TEMP\win-config-setup"
    if (Test-Path $WorkDir) { Remove-Item $WorkDir -Recurse -Force -ErrorAction SilentlyContinue }
    
    # Determine Repo URL
    if ([string]::IsNullOrWhiteSpace($Source)) {
        # Try to detect from command history if run via IRM
        $history = Get-History -Count 1 -ErrorAction SilentlyContinue
        if ($history.CommandLine -match "irm\s+['""]?(?<url>http[s]?://raw.githubusercontent.com/(?<user>[^/]+)/(?<repo>[^/]+)/)") {
             $Source = "$($Matches['user'])/$($Matches['repo'])"
             Write-Host " [Bootstrap] Auto-detected source: $Source" -ForegroundColor Gray
        } else {
             # Default fallback
             $Source = "YourUser/win-config" 
             Write-Warning " [Bootstrap] No source specified. Defaulting to $Source. Use -Source 'user/repo' to override."
        }
    }

    $RepoUrl = if ($Source -match "^http") { $Source } else { "https://github.com/$Source.git" }
    
    Write-Host " [Bootstrap] Cloning $RepoUrl ($Branch)..." -ForegroundColor Cyan
    try {
        git clone -b $Branch $RepoUrl $WorkDir --quiet --depth 1
    } catch {
        Write-Error "Failed to clone repository. Check URL and Internet connection."
        exit 1
    }
    $TargetDir = $WorkDir
}

# ---------------------------------------------------------
# 4. Launch Orchestrator
# ---------------------------------------------------------
$SetupScript = Join-Path $TargetDir "src\setup.ps1"

if (Test-Path $SetupScript) {
    Write-Host " [Bootstrap] Launching orchestrator..." -ForegroundColor Green
    # Pass remaining arguments or just defaults
    # Note: We don't pass -Roles here, user can modify setup.ps1 call or we could forward args.
    # For now, we just launch it.
    Set-Location $TargetDir
    & $SetupScript
} else {
    Write-Error "Could not find setup.ps1 at $SetupScript"
}