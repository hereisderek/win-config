function Invoke-RoleResolution {
    param(
        [Parameter(Mandatory=$true)] $Config,
        [Parameter(Mandatory=$true)] [string[]] $SelectedRoles
    )

    $CombinedApps = @()
    $CombinedSettings = @()
    $CombinedTasks = @()

    foreach ($roleName in $SelectedRoles) {
        if ($Config.roles.ContainsKey($roleName)) {
            $roleData = $Config.roles[$roleName]
            
            # Merge Apps
            if ($roleData.apps) {
                $CombinedApps += $roleData.apps
            }

            # Merge Settings (System Tweaks)
            if ($roleData.settings) {
                $CombinedSettings += $roleData.settings
            }

            # Merge Tasks (Specialized Tasks)
            if ($roleData.tasks) {
                $CombinedTasks += $roleData.tasks
            }
        } else {
            Write-Warning "Role '$roleName' not found in configuration."
        }
    }

    # Dedup Apps (by ID)
    # Config defines apps as objects: { id: "Vendor.App" }
    # We want to return unique objects.
    $UniqueApps = $CombinedApps | Sort-Object -Property id -Unique

    # Dedup Settings & Tasks (Strings)
    $UniqueSettings = $CombinedSettings | Select-Object -Unique
    $UniqueTasks = $CombinedTasks | Select-Object -Unique

    return @{
        Apps = $UniqueApps
        Settings = $UniqueSettings
        Tasks = $UniqueTasks
    }
}
Export-ModuleMember -Function Invoke-RoleResolution