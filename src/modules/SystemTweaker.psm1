function Invoke-SystemTweaks {
    param(
        [Object]$Config,
        [string[]]$Tweaks, # List of enabled tweak flags (e.g. "enable_game_mode")
        [switch]$DryRun
    )

    Write-Host "   Processing System Tweaks..." 

    # 1. Global Settings (from Config)
    if ($Config.preferences.show_hidden_files) {
        Set-RegistryValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "Hidden" 1 $DryRun
    }
    
    if ($Config.preferences.show_file_extensions) {
        Set-RegistryValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "HideFileExt" 0 $DryRun
    }

    if ($Config.system_settings.debloat_win11) {
       Remove-Bloatware -Config $Config -DryRun $DryRun
    }

    # 2. Role-based Tweaks (Flags)
    foreach ($tweak in $Tweaks) {
        switch ($tweak) {
            "enable_game_mode" {
                Write-Host "     [+] Enabling Game Mode preference..."
                Set-RegistryValue "HKCU:\Software\Microsoft\GameBar" "AllowAutoGameMode" 1 $DryRun
            }
            "disable_mouse_acceleration" {
                Write-Host "     [+] Disabling Mouse Acceleration..."
                Set-RegistryValue "HKCU:\Control Panel\Mouse" "MouseSpeed" "0" $DryRun
                Set-RegistryValue "HKCU:\Control Panel\Mouse" "MouseThreshold1" "0" $DryRun
                Set-RegistryValue "HKCU:\Control Panel\Mouse" "MouseThreshold2" "0" $DryRun
            }
            "set_dark_mode" {
                Write-Host "     [+] Enabling Dark Mode..."
                Set-RegistryValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "AppsUseLightTheme" 0 $DryRun
                Set-RegistryValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "SystemUsesLightTheme" 0 $DryRun
            }
            "enable_clipboard_history" {
                Write-Host "     [+] Enabling Clipboard History..."
                Set-RegistryValue "HKCU:\Software\Microsoft\Clipboard" "EnableClipboardHistory" 1 $DryRun
            }
            "disable_search_web_results" {
                Write-Host "     [+] Disabling Web Results in Search..."
                Set-RegistryValue "HKCU:\Software\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1 $DryRun
            }
            default {
                Write-Warning "     [?] Unknown tweak flag: $tweak"
            }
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
    param($Config, $DryRun)
    Write-Host "     [!] Debloating Windows..." -ForegroundColor Yellow
    
    $bloat = @("Microsoft.YourPhone", "Microsoft.GetHelp", "Microsoft.GetStarted", "Microsoft.BingNews", "Microsoft.BingWeather")
    if ($Config.system_settings.remove_preinstalled_apps) {
        $bloat = $Config.system_settings.remove_preinstalled_apps
    }
    
    foreach ($app in $bloat) {
        if ($DryRun) { Write-Host "       [DryRun] Remove-AppxPackage *$app*"; continue }
        Get-AppxPackage *$app* -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function Invoke-SystemTweaks