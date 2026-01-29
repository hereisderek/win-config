function Invoke-RoleResolution {
    param(
        [Parameter(Mandatory=$true)] $Config,
        [Parameter(Mandatory=$true)] [string[]] $SelectedRoles
    )

    $CombinedApps = @()
    $CombinedSettings = @()

    foreach ($roleName in $SelectedRoles) {
        if ($Config.roles.ContainsKey($roleName)) {
            $roleData = $Config.roles[$roleName]
            
            # Merge Apps
            if ($roleData.apps) {
                $CombinedApps += $roleData.apps
            }

            # Merge Settings
            if ($roleData.settings) {
                $CombinedSettings += $roleData.settings
            }
        } else {
            Write-Warning "Role '$roleName' not found in configuration."
        }
    }

    # Dedup Apps (by ID)
    # Depending on how parser returns generic lists, we convert to custom objects if needed or simply dedup
    # We assume 'id' is the unique key
    $UniqueApps = $CombinedApps | Sort-Object -Property id -Unique

    # Dedup Settings
    $UniqueSettings = $CombinedSettings | Select-Object -Unique

    return @{
        apps = $UniqueApps
        settings = $UniqueSettings
    }
}
Export-ModuleMember -Function Invoke-RoleResolution
