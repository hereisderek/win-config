function Invoke-AppInstall {
    param(
        [Parameter(Mandatory=$true)] $Apps,
        $Config
    )

    $installLocation = $null
    if ($Config.paths.install_root) {
        $installLocation = $Config.paths.install_root
    } elseif ($Config.preferences.default_install_location) {
        $installLocation = $Config.preferences.default_install_location
    }

    foreach ($app in $Apps) {
        $id = $app.id
        Write-Host " [Install] Checking $id..." -NoNewline

        # Simple check - naive approach using winget list
        # We assume ID matches what winget reports or we rely on idempotency of 'install'
        # 'winget list' is slow, so we might just try install and winget handles 'already installed'
        
        # Construct arguments
        $args = @("install", "--id", "$id", "--source", "winget", "--accept-package-agreements", "--accept-source-agreements", "--silent")
        
        # Check for location override (If supported context provided globally)
        # Note: WinGet location param is --location "path"
        if ($installLocation) {
             # We generally can't force this easily for all packages, 
             # but we can pass it. If installer doesn't support it, it might fail or ignore.
             # Safe approach: Only use if strictly required or interactive.
             # For this script, we'll append it and see. Many MSI/Inno setup support it.
             $args += "--location"
             $args += $installLocation
        }

        # Run WinGet
        Write-Host " Running..." -ForegroundColor Cyan
        $process = Start-Process -FilePath "winget" -ArgumentList $args -Wait -PassThru -NoNewWindow
        
        if ($process.ExitCode -eq 0) {
            Write-Host "   Success." -ForegroundColor Green
        } elseif ($process.ExitCode -eq -1978335189) { 
            # "No update available" or "Already installed" often returns specific codes
             Write-Host "   Already installed / No update." -ForegroundColor Green
        } else {
            Write-Host "   Failed (Exit Code: $($process.ExitCode))." -ForegroundColor Red
        }
    }
}
Export-ModuleMember -Function Invoke-AppInstall
