function Invoke-Task-install_jdk {
    param($Config, $DryRun)
    if ($DryRun) { Write-Host "   [DryRun] Installing JDK 17 (LTS)..."; return }
    
    # Check if already installed to avoid redundant winget calls if not needed, 
    # though AppInstaller handles this too. 
    # This task might be useful if not using the App list for JDK.
    Write-Host "   Installing Microsoft OpenJDK 17..."
    winget install --id Microsoft.OpenJDK.17 -e --silent --accept-package-agreements
}

function Invoke-Task-setup_android_sdk_paths {
    param($Config, $DryRun)
    Write-Host "   Configuring Android HOME variables..."
    if ($DryRun) { return }

    # Assuming default install location for now, or user provided
    $sdkPath = "$env:LOCALAPPDATA\Android\Sdk"
    [System.Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdkPath, "User")
    
    # Add platform-tools to path
    $currentPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notmatch "platform-tools") {
        [System.Environment]::SetEnvironmentVariable("Path", $currentPath + ";$sdkPath\platform-tools", "User")
    }
}

function Invoke-Task-setup_wsl2 {
    param($Config, $DryRun)
    Write-Host "   Enabling WSL2 features..."
    if ($DryRun) { return }
    
    dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
    dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
    
    Write-Warning "   WSL enabled. A reboot will be required."
}

function Invoke-Task-git_config {
    param($Config, $DryRun)
    # Expects config to have tasks_config.git_config
    $name = $Config.tasks_config.git_config.user_name
    $email = $Config.tasks_config.git_config.user_email
    
    if (-not $name -or -not $email) {
        Write-Warning "   [!] Git config missing in tasks_config. Skipping."
        return
    }

    Write-Host "   Setting Git Global Config to $name / $email"
    if ($DryRun) { return }

    git config --global user.name "$name"
    git config --global user.email "$email"
    git config --global core.autocrlf false
}

Export-ModuleMember -Function Invoke-Task-*