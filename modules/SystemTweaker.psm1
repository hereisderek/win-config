function Invoke-SystemTweaks {
    param(
        [string[]] $Settings,
        $Config
    )

    # Global Preferences
    if ($Config.preferences.show_hidden_files) { Show-HiddenFiles }
    if ($Config.preferences.set_dark_mode -or $Settings -contains "set_dark_mode") { Set-DarkMode } # Simple logic merge
    
    # Path Configuration
    if ($Config.paths) {
        Setup-CustomPaths -Paths $Config.paths
    }

    # Global Debloat Phase
    if ($Config.system_settings.debloat_win11) {
        Write-Host " [System] Running Debloat tasks..." -ForegroundColor Magenta
        Remove-Bloatware -List $Config.system_settings.remove_preinstalled_apps
    }

    # Process Individual Settings flags
    foreach ($setting in $Settings) {
        switch ($setting) {
            "enable_wsl" { Enable-WSL }
            "enable_clipboard_history" { Enable-ClipboardHistory }
            "show_hidden_files" { Show-HiddenFiles }
            "set_dark_mode" { Set-DarkMode }
            "enable_game_mode" { Enable-GameMode }
            "disable_search_web_results" { Set-SearchSettings -DisableWebSearch }
            "disable_mouse_acceleration" { Disable-MouseAcceleration }
            default { Write-Host " [System] Unknown setting: $setting" -ForegroundColor Yellow }
        }
    }
}

function Set-SearchSettings {
    param([switch]$DisableWebSearch)
    if ($DisableWebSearch) {
        Write-Host " [System] Disabling Bing search from Start Menu..."
        $key = "HKCU:\Software\Policies\Microsoft\Windows\Explorer"
        if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
        Set-ItemProperty -Path $key -Name "DisableSearchBoxSuggestions" -Value 1 -Force
    }
}

function Disable-MouseAcceleration {
    Write-Host " [System] Disabling Mouse Acceleration..."
    $key = "HKCU:\Control Panel\Mouse"
    Set-ItemProperty -Path $key -Name "MouseSpeed" -Value "0" -Force
    Set-ItemProperty -Path $key -Name "MouseThreshold1" -Value "0" -Force
    Set-ItemProperty -Path $key -Name "MouseThreshold2" -Value "0" -Force
}

function Remove-Bloatware {
    param($List)
    foreach ($app in $List) {
        Write-Host "   Removing $app..." -NoNewline
        Get-AppxPackage *$app* | Remove-AppxPackage -ErrorAction SilentlyContinue
        Write-Host " Done." -ForegroundColor Green
    }
}

function Enable-WSL {
    Write-Host " [System] Enabling WSL..."
    dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
    dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
}

function Enable-ClipboardHistory {
    Write-Host " [System] Enabling Clipboard History..."
    # Registry key for clipboard history
    $key = "HKCU:\Software\Microsoft\Clipboard"
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    Set-ItemProperty -Path $key -Name "EnableClipboardHistory" -Value 1 -Force
}

function Show-HiddenFiles {
    Write-Host " [System] Showing Hidden Files..."
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "Hidden" -Value 1 -Force
}

function Set-DarkMode {
    Write-Host " [System] Setting Dark Mode..."
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "AppsUseLightTheme" -Value 0 -Force
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "SystemUsesLightTheme" -Value 0 -Force
}

function Enable-GameMode {
     Write-Host " [System] Enabling Game Mode..."
     # Game Mode is usually on by default in Win11, represented by 'AllowAutoGameMode'
     $key = "HKCU:\Software\Microsoft\GameBar"
     if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
     Set-ItemProperty -Path $key -Name "AllowAutoGameMode" -Value 1 -Force
     Set-ItemProperty -Path $key -Name "AutoGameModeEnabled" -Value 1 -Force
}

function Setup-CustomPaths {
    param($Paths)
    
    # Create directories
    foreach ($key in @('install_root', 'library_root', 'workspace_root')) {
        if ($Paths.$key) {
            $target = $Paths.$key
            if (-not (Test-Path $target)) {
                Write-Host " [Paths] Creating $target..."
                New-Item -Path $target -ItemType Directory -Force | Out-Null
            }
        }
    }

    # Set Environment Variables
    if ($Paths.workspace_root) {
        Write-Host " [Paths] Setting WORKSPACE env var..."
        [System.Environment]::SetEnvironmentVariable('WORKSPACE', $Paths.workspace_root, [System.EnvironmentVariableTarget]::User)
    }
    if ($Paths.library_root) {
        Write-Host " [Paths] Setting LIB_ROOT env var..."
        [System.Environment]::SetEnvironmentVariable('LIB_ROOT', $Paths.library_root, [System.EnvironmentVariableTarget]::User)
    }

    # User Shell Folders Redirection
    if ($Paths.redirect_user_folders -and $Paths.user_data_root) {
        Set-UserShellFolders -Root $Paths.user_data_root
    }
}

function Set-UserShellFolders {
    param($Root)
    Write-Host " [System] Redirecting User Shell Folders to $Root..."
    if (-not (Test-Path $Root)) { New-Item -Path $Root -ItemType Directory -Force | Out-Null }
    
    $commonFolders = @{
        "Desktop"   = "$Root\Desktop"
        "Personal"  = "$Root\Documents"
        "My Pictures" = "$Root\Pictures"
        "My Music"  = "$Root\Music"
        "My Video"  = "$Root\Videos"
        "{374DE290-123F-4565-9164-39C4925E467B}" = "$Root\Downloads"
    }

    $keyPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders"
    
    foreach ($name in $commonFolders.Keys) {
        $targetPath = $commonFolders[$name]
        if (-not (Test-Path $targetPath)) {
             New-Item -Path $targetPath -ItemType Directory -Force | Out-Null
        }
        Set-ItemProperty -Path $keyPath -Name $name -Value $targetPath -Force
    }
    Write-Host "   Note: A restart or sign-out is required for folder redirection." -ForegroundColor Yellow
}

Export-ModuleMember -Function Invoke-SystemTweaks
