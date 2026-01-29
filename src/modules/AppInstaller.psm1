
function Invoke-AppInstall {
    param(
        [string[]]$Apps,
        [hashtable]$Overrides,
        [hashtable]$GlobalSettings,
        [switch]$DryRun
    )

    foreach ($appId in $Apps) {
        Write-Host "   Processing $appId..." -NoNewline

        # 1. Check if installed
        $check = winget list --id $appId --exact --source winget
        if ($check -match $appId) {
            Write-Host " [INSTALLED]" -ForegroundColor Green
            continue
        }

        Write-Host " [INSTALLING]" -ForegroundColor Yellow

        if ($DryRun) {
            Write-Host "     [DryRun] Would execute: winget install --id $appId"
            continue
        }

        # 2. Prepare Arguments
        $args = @("install", "--id", "$appId", "--accept-package-agreements", "--accept-source-agreements", "--source", "winget")
        
        # Apply Overrides
        if ($Overrides.ContainsKey($appId)) {
            $ovr = $Overrides[$appId]
            if ($ovr.silent) { $args += "--silent" }
            if ($ovr.parameters) { $args += "--override", $ovr.parameters }
            # Custom Location support (if supported by installer)
            # Note: winget --location is experimental or installer dependent
            if ($GlobalSettings.install_root -and -not $ovr.disable_custom_root) {
                 $args += "--location", $GlobalSettings.install_root
            }
        } 
        else {
            # Defaults
            $args += "--silent"
        }

        # 3. Execute
        try {
            $p = Start-Process -FilePath "winget" -ArgumentList $args -Wait -PassThru -NoNewWindow
            if ($p.ExitCode -eq 0) {
                Write-Host "     Success" -ForegroundColor Green
            } else {
                Write-Error "     Failed with exit code $($p.ExitCode)"
            }
        } catch {
            Write-Error "     Failed to execute winget: $_"
        }
    }
}

Export-ModuleMember -Function Invoke-AppInstall
