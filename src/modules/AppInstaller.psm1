function Invoke-AppInstall {
    param(
        [Parameter(Mandatory=$true)] [object[]]$Apps,
        [hashtable]$Overrides,
        [hashtable]$GlobalSettings,
        [switch]$DryRun
    )

    foreach ($appItem in $Apps) {
        # Handle both string and object input for flexibility
        if ($appItem -is [string]) {
            $appId = $appItem
        } elseif ($appItem.PSObject.Properties['id']) {
            $appId = $appItem.id
        } else {
            Write-Warning "Skipping invalid app entry: $appItem"
            continue
        }

        Write-Host "   Processing $appId..." -NoNewline

        # 1. Check if installed
        # We use 'winget list' to check. This can be slow, but it's reliable.
        # Adding --source winget to ensure we match the ID from winget source if possible, 
        # but installed apps might not show source.
        $check = winget list --id $appId --exact --accept-source-agreements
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
            # Custom Location support
            if ($GlobalSettings.install_root -and -not $ovr.disable_custom_root) {
                 $args += "--location", $GlobalSettings.install_root
            }
        } 
        else {
            # Default behavior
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