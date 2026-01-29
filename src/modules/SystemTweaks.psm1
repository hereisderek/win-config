
function Invoke-SystemTweaks {
    param(
        [Object]$Config,
        [Array]$Tweaks,
        [switch]$DryRun
    )

    Write-Host "   Processing System Tweaks..." 

    # Global Settings
    if ($Config.settings.show_hidden_files) {
        Set-RegistryValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Hidden" 1 $DryRun
    }
    
    if ($Config.settings.show_extensions) {
        Set-RegistryValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "HideFileExt" 0 $DryRun
    }

    if ($Config.settings.debloat_windows) {
       Remove-Bloatware -DryRun $DryRun
    }

    # Role-based tweaks
    foreach ($TweakSet in $Tweaks) {
        if ($TweakSet.game_mode) {
           Write-Host "     [+] Enabling Game Mode preference (registry)..."
           Set-RegistryValue "HKCU:\Software\Microsoft\GameBar" "AllowAutoGameMode" 1 $DryRun
        }
    }
}

function Set-RegistryValue {
    param($Path, $Name, $Value, $Dry)
    if ($Dry) { Write-Host "     [DryRun] Set-ItemProperty -Path $Path -Name $Name -Value $Value"; return }
    
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Force
}

function Remove-Bloatware {
    param($DryRun)
    Write-Host "     [!] Debloating Windows..." -ForegroundColor Yellow
    $bloat = @("Microsoft.YourPhone", "Microsoft.GetHelp", "Microsoft.GetStarted", "Microsoft.BingNews", "Microsoft.BingWeather")
    
    foreach ($app in $bloat) {
        if ($DryRun) { Write-Host "       [DryRun] Remove-AppxPackage *$app*"; continue }
        Get-AppxPackage *$app* -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function Invoke-SystemTweaks
