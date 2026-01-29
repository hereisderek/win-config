<#
.SYNOPSIS
    Interactive App Selector and Installer
.DESCRIPTION
    Parses apps.yaml, presents a TUI to select apps, and installs them via Winget.
    Can also run non-interactively if -Targets are provided.
.PARAMETER Targets
    List of App IDs or Names to install immediately without TUI.
#>

param (
    [string]$ConfigPath = "$PSScriptRoot\apps.yaml",
    [string[]]$Targets = @()
)

# --- Winget Helper ---
function Get-InstalledApps {
    Write-Host "Detecting installed apps... This may take a moment." -ForegroundColor Cyan
    $list = winget list --accept-source-agreements
    $installedIds = @{}
    
    foreach ($line in $list) {
        if ($line -match "\s+([a-zA-Z0-9\-\.]+\.[a-zA-Z0-9\-\.]+)\s+") {
            $id = $matches[1]
            $installedIds[$id] = $true
        }
    }
    return $installedIds
}

function Install-Apps {
    param (
        $Apps,
        $Location,
        $DefaultScope
    )

    if ($Apps.Count -eq 0) {
        Write-Warning "No apps to install."
        return
    }

    Write-Host "Selected Apps:" -ForegroundColor Green
    $Apps | ForEach-Object { 
        $status = if ($_.IsInstalled) { "(Update/Reinstall)" } else { "(New Install)" }
        Write-Host " - $($_.Name) $status" 
    }
    
    Write-Host "`nTarget: $Location"
    Write-Host "Scope:  $DefaultScope"
    
    foreach ($app in $Apps) {
        Write-Host "`nProcessing $($app.Name)..." -ForegroundColor Cyan
        
        $scope = $DefaultScope
        if ($app.Scope -and $app.Scope -ne "user") { $scope = $app.Scope }

        $args = "install --id $($app.Id) --scope $scope --accept-source-agreements --accept-package-agreements --disable-interactivity"
        
        if ($Location) {
            $args += " --location `"$Location`""
        }

        Start-Process winget -ArgumentList $args -Wait -NoNewWindow
    }
    Write-Host "`nInstallation Complete!" -ForegroundColor Green
}

# --- YAML Parsing Helper ---
function Parse-SimpleYaml {
    param ([string]$Path)
    
    $lines = Get-Content $Path
    
    $data = @()
    $currentGroup = $null
    $currentApp = $null

    foreach ($line in $lines) {
        if ($line -match "^(\s*)-\s*name:\s*['`"]?([^'`"]+)['`"]?") {
            $indent = $matches[1]
            $name = $matches[2]
            
            if ($indent.Length -eq 0) { 
                # Root level (0 indent) -> Group
                $currentGroup = [PSCustomObject]@{
                    GroupName = $name
                    Apps = @()
                    Expanded = $true 
                }
                $data += $currentGroup
                $currentApp = $null 
            }
            else {
                # Indented -> App
                if ($currentGroup) {
                    $currentApp = [PSCustomObject]@{
                        Name = $name
                        Id = ""
                        Selected = $false
                        Scope = "user"
                        IsInstalled = $false 
                    }
                    $currentGroup.Apps += $currentApp
                }
            }
        }
        elseif ($line -match "^\s+id:\s*['`"]?([^'`"]+)['`"]?") {
            if ($currentApp) { $currentApp.Id = $matches[1] }
        }
        elseif ($line -match "^\s+selected:\s*(true|false)") {
            if ($currentApp) { $currentApp.Selected = ($matches[1] -eq 'true') }
        }
        elseif ($line -match "^\s+scope:\s*['`"]?([^'`"]+)['`"]?") {
            if ($currentApp) { $currentApp.Scope = $matches[1] }
        }
    }
    return $data
}

# --- TUI Functions ---

function Draw-UI {
    param (
        $Groups,
        $CursorIndex,
        $ScrollOffset,
        $MaxHeight,
        $InstallPath,
        $DefaultScope
    )
    
    [Console]::Clear()
    Write-Host "=== Interactive App Installer ===" -ForegroundColor Cyan
    Write-Host " [Space] Toggle  [Enter] Collapse/Expand  [I] Install  [Q] Quit" -ForegroundColor DarkGray
    Write-Host " [L] Location: " -NoNewline; Write-Host "$InstallPath " -NoNewline -ForegroundColor Yellow
    Write-Host " [S] Scope: " -NoNewline; Write-Host "$DefaultScope" -ForegroundColor Magenta
    
    Write-Host "---------------------------------"
    Write-Host " Legend: " -NoNewline
    Write-Host "[x] Update " -ForegroundColor Green -NoNewline
    Write-Host "[ ] Installed " -ForegroundColor DarkYellow -NoNewline
    Write-Host "[x] Install " -ForegroundColor Cyan -NoNewline
    Write-Host "[ ] Ignore " -ForegroundColor DarkGray
    Write-Host "---------------------------------"
    
    $flattenedList = Get-FlattenedList $Groups
    
    for ($i = 0; $i -lt $MaxHeight; $i++) {
        $renderIndex = $i + $ScrollOffset
        if ($renderIndex -ge $flattenedList.Count) { break }
        
        $item = $flattenedList[$renderIndex]
        $prefix = "   "
        $color = "White"
        
        if ($renderIndex -eq $CursorIndex) {
            $prefix = " > "
            $color = "Cyan" 
        }
        
        if ($item.Type -eq "Group") {
            $expandIcon = if ($item.Object.Expanded) { "[-]" } else { "[+]" }
            Write-Host "$prefix$expandIcon $($item.Object.GroupName)" -ForegroundColor DarkGreen
        } else {
            $app = $item.Object
            $status = "[ ]"
            $lineColor = "Gray"

            if ($app.IsInstalled) {
                if ($app.Selected) {
                    $status = "[x]"
                    $lineColor = "Green" 
                } else {
                    $status = "[ ]" 
                    $lineColor = "DarkYellow" 
                }
            } else {
                if ($app.Selected) {
                    $status = "[x]"
                    $lineColor = "Cyan" 
                } else {
                    $status = "[ ]"
                    $lineColor = "DarkGray" 
                }
            }
            
            if ($renderIndex -eq $CursorIndex) { $lineColor = "White"; $prefix = " > " }
            
            $suffix = ""
            if ($app.IsInstalled) { $suffix = " (Installed)" }

            Write-Host "$prefix  $status $($app.Name)$suffix" -ForegroundColor $lineColor
        }
    }
}

function Get-FlattenedList {
    param ($Groups)
    $list = @()
    foreach ($g in $Groups) {
        $list += [PSCustomObject]@{ Type = "Group"; Object = $g }
        if ($g.Expanded) {
            foreach ($a in $g.Apps) {
                $list += [PSCustomObject]@{ Type = "App"; Object = $a }
            }
        }
    }
    return $list
}

# --- Main Logic ---

if (-not (Test-Path $ConfigPath)) {
    Write-Error "Config file not found at $ConfigPath"
    exit 1
}

$groups = Parse-SimpleYaml -Path $ConfigPath
$installedMap = Get-InstalledApps
foreach ($g in $groups) {
    foreach ($a in $g.Apps) {
        if ($installedMap.ContainsKey($a.Id)) {
            $a.IsInstalled = $true
        }
    }
}

$installLocation = "D:\Programs"
$defaultScope = "machine"

# --- Non-Interactive Mode ---
if ($Targets.Count -gt 0) {
    Write-Host "Non-Interactive Mode Activated" -ForegroundColor Yellow
    $appsToInstall = @()
    
    foreach ($g in $groups) {
        foreach ($a in $g.Apps) {
            if ($Targets -contains $a.Id -or $Targets -contains $a.Name) {
                $appsToInstall += $a
            }
        }
    }

    if ($appsToInstall.Count -eq 0) {
        Write-Error "No matching apps found for targets: $($Targets -join ', ')"
        exit 1
    }

    Install-Apps -Apps $appsToInstall -Location $installLocation -DefaultScope $defaultScope
    exit 0
}

# --- Interactive Mode ---
$cursor = 0
$scroll = 0

while ($true) {
    $flattened = Get-FlattenedList $groups
    $maxRenderHeight = $Host.UI.RawUI.WindowSize.Height - 8 # Adjusted for Legend
    if ($maxRenderHeight -lt 5) { $maxRenderHeight = 10 }

    if ($cursor -ge $flattened.Count) { $cursor = $flattened.Count - 1 }
    if ($cursor -lt 0) { $cursor = 0 }

    $currentItem = $flattened[$cursor]
    
    Draw-UI -Groups $groups -CursorIndex $cursor -ScrollOffset $scroll -MaxHeight $maxRenderHeight -InstallPath $installLocation -DefaultScope $defaultScope
    
    $key = [Console]::ReadKey($true)
    
    switch ($key.Key) {
        "UpArrow" {
            if ($cursor -gt 0) { 
                $cursor--
                if ($cursor -lt $scroll) { $scroll = $cursor }
            }
        }
        "DownArrow" {
            if ($cursor -lt $flattened.Count - 1) { 
                $cursor++ 
                if ($cursor -ge $scroll + $maxRenderHeight) { $scroll = $cursor - $maxRenderHeight + 1 }
            }
        }
        "Spacebar" {
            if ($currentItem.Type -eq "App") {
                $currentItem.Object.Selected = -not $currentItem.Object.Selected
            }
            elseif ($currentItem.Type -eq "Group") {
                $newState = -not $currentItem.Object.Apps[0].Selected 
                foreach ($app in $currentItem.Object.Apps) {
                    $app.Selected = $newState
                }
            }
        }
        "Enter" {
             if ($currentItem.Type -eq "Group") {
                $currentItem.Object.Expanded = -not $currentItem.Object.Expanded
            }
        }
        "L" {
            Write-Host "`nEnter new install location (empty to keep current): " -NoNewline -ForegroundColor Yellow
            $input = Read-Host
            if (-not [string]::IsNullOrWhiteSpace($input)) { $installLocation = $input }
        }
        "S" {
            if ($defaultScope -eq "user") { $defaultScope = "machine" } else { $defaultScope = "user" }
        }
        "Q" {
            Write-Host "`nQuit? (Y/N)" -NoNewline -ForegroundColor Red
            $q = [Console]::ReadKey($true)
            if ($q.Key -eq "Y") { exit }
        }
        "I" {
            [Console]::Clear()
            
            $appsToInstall = @()
            foreach ($g in $groups) {
                foreach ($a in $g.Apps) {
                    if ($a.Selected) { $appsToInstall += $a }
                }
            }

            if ($appsToInstall.Count -gt 0) {
                Write-Host "`nPress 'Y' to confirm and install, any other key to cancel."
                $confirm = [Console]::ReadKey($true)
                if ($confirm.Key -eq "Y") {
                    Install-Apps -Apps $appsToInstall -Location $installLocation -DefaultScope $defaultScope
                    exit
                }
            } else {
                 Write-Warning "No apps selected."
                 Start-Sleep -Seconds 1
            }
        }
    }
}
