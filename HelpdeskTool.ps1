<#
.SYNOPSIS
    IT Helpdesk Tool - All-in-One System Utility
.DESCRIPTION
    A powerful IT Helpdesk swiss-army-knife script.
    Run with:  irm https://raw.githubusercontent.com/YOUR_USER/HelpdeskTool/main/HelpdeskTool.ps1 | iex
.NOTES
    Author:  Zamin
    Version: 2.0
    Requires: PowerShell 5.1+ | Run as Administrator
#>

# ╔══════════════════════════════════════════════════════════════╗
# ║              ADMIN ELEVATION & ENVIRONMENT                  ║
# ╚══════════════════════════════════════════════════════════════╝

$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Requesting Administrator privileges..." -ForegroundColor Yellow
    # When running from irm | iex we don't have a script file, so re-download and run elevated
    $scriptUrl = "https://raw.githubusercontent.com/YOUR_USER/HelpdeskTool/main/HelpdeskTool.ps1"
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm '$scriptUrl' | iex`""
    exit
}

# Set console title
$Host.UI.RawUI.WindowTitle = "IT Helpdesk Tool v2.0"

# ╔══════════════════════════════════════════════════════════════╗
# ║                      UI FUNCTIONS                           ║
# ╚══════════════════════════════════════════════════════════════╝

function Show-Menu {
    param (
        [string]$Title,
        [hashtable]$Options
    )

    Clear-Host
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor DarkCyan
    Write-Host "  ║                                          ║" -ForegroundColor DarkCyan
    Write-Host "  ║      IT HELPDESK TOOL  v2.0              ║" -ForegroundColor DarkCyan
    Write-Host "  ║      github.com/YOUR_USER/HelpdeskTool   ║" -ForegroundColor DarkCyan
    Write-Host "  ║                                          ║" -ForegroundColor DarkCyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor DarkCyan
    Write-Host ""
    Write-Host "  ┌──────────────────────────────────────────┐" -ForegroundColor Cyan
    Write-Host "  │  $($Title.PadRight(40)) │" -ForegroundColor Cyan
    Write-Host "  └──────────────────────────────────────────┘" -ForegroundColor Cyan
    Write-Host ""

    foreach ($key in ($Options.Keys | Sort-Object)) {
        Write-Host "     [$key] $($Options[$key])" -ForegroundColor White
    }
    Write-Host ""
    Write-Host "     [Q] Quit" -ForegroundColor DarkGray
    Write-Host ""
}

function Get-UserChoice {
    $choice = Read-Host "  Select an option"
    return $choice.ToUpper()
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                   ANTIVIRUS MODULE                          ║
# ╚══════════════════════════════════════════════════════════════╝

function Get-AntivirusStatus {
    Write-Host "`n  Scanning for Antivirus products..." -ForegroundColor Cyan
    try {
        $avProducts = Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntivirusProduct -ErrorAction Stop
        if ($avProducts) {
            foreach ($av in $avProducts) {
                if ($av.displayName -notmatch "Windows Defender" -and $av.displayName -notmatch "Security Center") {
                    Write-Host "  Found: $($av.displayName) (State: $($av.productState))" -ForegroundColor Green
                }
            }
        }
        else {
            Write-Host "  No third-party Antivirus products detected." -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host "  Error querying WMI: $_" -ForegroundColor Red
    }
}

function Get-InstalledAntivirus {
    Write-Host "  Searching for security software (Antivirus, VPN, Firewall)..." -ForegroundColor Cyan

    $keywords = "*Antivirus*", "*Security*", "*Total Protection*", "*Internet Security*", "*Malwarebytes*", "*VPN*", "*Firewall*", "*Guard*", "*Shield*"
    $packages = Get-Package -Name $keywords -ErrorAction SilentlyContinue

    $filteredPackages = $packages | Where-Object {
        $name = $_.Name
        $name -notmatch "Microsoft" -and
        $name -notmatch "Windows" -and
        $name -notmatch "Driver" -and
        $name -notmatch "Runtime" -and
        $name -notmatch "Redistributable" -and
        $name -notmatch "\.NET" -and
        $name -notmatch "^KB\d+" -and
        $name -notmatch "Update for" -and
        $name -notmatch "Security Update"
    }

    if ($filteredPackages) {
        return $filteredPackages
    }
    else {
        Write-Host "  No third-party security software found." -ForegroundColor Yellow
        return $null
    }
}

function Uninstall-Antivirus {
    $packages = Get-InstalledAntivirus
    if ($packages) {
        Write-Host "`n  Select Antivirus to uninstall:" -ForegroundColor Cyan
        for ($i = 0; $i -lt $packages.Count; $i++) {
            Write-Host "   [$($i+1)] $($packages[$i].Name)"
        }

        $selection = Read-Host "`n  Enter number to uninstall (0 to cancel)"
        if ($selection -match "^\d+$" -and $selection -gt 0 -and $selection -le $packages.Count) {
            $pkg = $packages[$selection - 1]
            $confirm = Read-Host "  Are you sure you want to uninstall '$($pkg.Name)'? (Y/N)"
            if ($confirm -eq 'Y') {
                Write-Host "  Uninstalling $($pkg.Name)..." -ForegroundColor Magenta
                try {
                    $pkg | Uninstall-Package -Force -ErrorAction Stop
                    Write-Host "  Uninstallation initiated/completed." -ForegroundColor Green
                }
                catch {
                    Write-Host "  Failed to uninstall: $_" -ForegroundColor Red
                }
            }
        }
    }
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                   NETWORK MODULE                            ║
# ╚══════════════════════════════════════════════════════════════╝

function Clear-DNSCache {
    Write-Host "`n  Flushing DNS Cache..." -ForegroundColor Cyan
    Clear-DnsClientCache
    Write-Host "  DNS Cache Flushed." -ForegroundColor Green
    Pause
}

function Reset-Network {
    Write-Host "`n  WARNING: This will reset your network adapters and requires a reboot." -ForegroundColor Red
    $confirm = Read-Host "  Do you want to continue? (Y/N)"
    if ($confirm -eq 'Y') {
        Write-Host "  Resetting Winsock..."
        netsh winsock reset
        Write-Host "  Resetting IP..."
        netsh int ip reset
        Write-Host "  Releasing IP..."
        ipconfig /release
        Write-Host "  Renewing IP..."
        ipconfig /renew
        Write-Host "  Flushing DNS..."
        ipconfig /flushdns

        Write-Host "`n  Network reset complete. Please restart your computer." -ForegroundColor Yellow
        Pause
    }
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                    GAMES MODULE                             ║
# ╚══════════════════════════════════════════════════════════════╝

function Get-InstalledGames {
    Write-Host "  Searching for installed games..." -ForegroundColor Cyan
    $paths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )

    $games = @()
    $keywords = @("Steam", "Epic", "Ubisoft", "Electronic Arts", "GOG", "Bethesda", "Rockstar", "Valve", "Game")

    foreach ($path in $paths) {
        $keys = Get-ItemProperty $path -ErrorAction SilentlyContinue
        foreach ($key in $keys) {
            if ($key.DisplayName) {
                $isGame = $false
                if ($key.Publisher -in $keywords) { $isGame = $true }
                foreach ($k in $keywords) { if ($key.DisplayName -match $k) { $isGame = $true } }
                if ($key.InstallLocation -match "SteamLibrary" -or $key.InstallLocation -match "Games") { $isGame = $true }

                if ($isGame) {
                    $games += [PSCustomObject]@{
                        Name            = $key.DisplayName
                        Publisher       = $key.Publisher
                        UninstallString = $key.UninstallString
                        KeyPath         = $key.PSPath
                    }
                }
            }
        }
    }
    return $games
}

function Uninstall-Game {
    $games = Get-InstalledGames
    if ($games) {
        Write-Host "`n  Select Game(s) to uninstall:" -ForegroundColor Cyan
        for ($i = 0; $i -lt $games.Count; $i++) {
            Write-Host "   [$($i+1)] $($games[$i].Name) ($($games[$i].Publisher))"
        }

        $selection = Read-Host "`n  Enter number to uninstall (0 to cancel)"
        if ($selection -match "^\d+$" -and $selection -gt 0 -and $selection -le $games.Count) {
            $game = $games[$selection - 1]
            $confirm = Read-Host "  Are you sure you want to uninstall '$($game.Name)'? (Y/N)"
            if ($confirm -eq 'Y') {
                Write-Host "  Launching uninstaller for $($game.Name)..." -ForegroundColor Magenta
                try {
                    if ($game.UninstallString) {
                        Start-Process cmd -ArgumentList "/c $($game.UninstallString)" -Wait
                        Write-Host "  Uninstaller finished." -ForegroundColor Green
                    }
                    else {
                        Write-Host "  No uninstall string found." -ForegroundColor Red
                    }
                }
                catch {
                    Write-Host "  Failed to launch uninstaller: $_" -ForegroundColor Red
                }
            }
        }
    }
    else {
        Write-Host "  No games detected." -ForegroundColor Yellow
    }
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                   DRIVERS MODULE                            ║
# ╚══════════════════════════════════════════════════════════════╝

function Get-DriverInfo {
    Write-Host "`n  Getting Driver Information..." -ForegroundColor Cyan
    $driverCount = (Get-CimInstance Win32_PnPSignedDriver).Count
    Write-Host "  Total Drivers Found: $driverCount" -ForegroundColor Green
}

function Export-Drivers {
    Write-Host "`n  This will export all third-party drivers to a folder." -ForegroundColor Cyan
    Write-Host "  You can use this folder to set up another PC of the same model instantly." -ForegroundColor Gray

    $destPath = Read-Host "  Enter destination path (e.g., C:\DriversBackup)"
    if ([string]::IsNullOrWhiteSpace($destPath)) { return }

    if (-not (Test-Path $destPath)) {
        New-Item -ItemType Directory -Path $destPath -Force | Out-Null
    }

    Write-Host "  Exporting drivers... This may take a few minutes." -ForegroundColor Magenta
    try {
        Start-Process -FilePath "dism.exe" -ArgumentList "/online /export-driver /destination:`"$destPath`"" -Wait -NoNewWindow
        Write-Host "  Export Complete! Drivers are in $destPath" -ForegroundColor Green
    }
    catch {
        Write-Host "  Export failed: $_" -ForegroundColor Red
    }
}

function Install-Drivers {
    Write-Host "`n  Mass Driver Installer" -ForegroundColor Cyan
    Write-Host "  This will recursively install all .INF files from a folder." -ForegroundColor Gray

    $sourcePath = Read-Host "  Enter source path containing drivers (e.g., USB drive)"
    if ([string]::IsNullOrWhiteSpace($sourcePath) -or -not (Test-Path $sourcePath)) {
        Write-Host "  Invalid path." -ForegroundColor Red
        return
    }

    Write-Host "  Installing drivers... Please wait." -ForegroundColor Magenta
    try {
        Start-Process -FilePath "pnputil.exe" -ArgumentList "/add-driver `"$sourcePath\*.inf`" /subdirs /install" -Wait -NoNewWindow
        Write-Host "  Installation process finished." -ForegroundColor Green
    }
    catch {
        Write-Host "  Installation failed: $_" -ForegroundColor Red
    }
}

function Export-SpecificDriver {
    Write-Host "`n  Scanning devices (matching Device Manager)..." -ForegroundColor Cyan

    $devices = Get-PnpDevice -PresentOnly | Where-Object {
        $_.Class -and $_.Class -notin @(
            'SoftwareComponent', 'SoftwareDevice',
            'Volume', 'VolumeSnapshot', 'Computer', 'System',
            'Processor', 'SecurityDevices', 'Firmware', 'UCM'
        )
    } | Sort-Object Class, FriendlyName

    if (-not $devices) {
        Write-Host "  No devices found." -ForegroundColor Yellow
        return
    }

    $groupedDevices = $devices | Group-Object Class | Sort-Object Name

    Write-Host "`n  Select a Device Category:" -ForegroundColor Cyan
    for ($i = 0; $i -lt $groupedDevices.Count; $i++) {
        $group = $groupedDevices[$i]
        Write-Host "   [$($i+1)] $($group.Name) ($($group.Count) devices)"
    }
    Write-Host "   [0] Cancel"

    $catSelection = Read-Host "`n  Enter category number"
    if ($catSelection -match "^\d+$" -and [int]$catSelection -gt 0 -and [int]$catSelection -le $groupedDevices.Count) {
        $selectedGroup = $groupedDevices[$catSelection - 1]
        $categoryDevices = $selectedGroup.Group | Sort-Object FriendlyName

        Write-Host "`n  Devices in '$($selectedGroup.Name)':" -ForegroundColor Cyan
        for ($j = 0; $j -lt $categoryDevices.Count; $j++) {
            $d = $categoryDevices[$j]
            Write-Host "   [$($j+1)] $($d.FriendlyName)"
        }
        Write-Host "   [0] Cancel"

        $devSelection = Read-Host "`n  Enter device number to export driver for"
        if ($devSelection -match "^\d+$" -and [int]$devSelection -gt 0 -and [int]$devSelection -le $categoryDevices.Count) {
            $selectedDevice = $categoryDevices[$devSelection - 1]

            $driverInfo = Get-CimInstance Win32_PnPSignedDriver | Where-Object {
                $_.DeviceID -eq $selectedDevice.InstanceId
            } | Select-Object -First 1

            $infName = $driverInfo.InfName

            if ([string]::IsNullOrWhiteSpace($infName)) {
                Write-Host "  Error: No INF file associated with '$($selectedDevice.FriendlyName)'. It may be a built-in Windows driver." -ForegroundColor Red
                return
            }

            Write-Host "  Driver INF: $infName" -ForegroundColor Gray
            $destPath = Read-Host "  Enter destination path (e.g., C:\Drivers\MyDevice)"
            if ([string]::IsNullOrWhiteSpace($destPath)) { return }
            if (-not (Test-Path $destPath)) { New-Item -ItemType Directory -Path $destPath -Force | Out-Null }

            Write-Host "  Exporting driver [$infName] for '$($selectedDevice.FriendlyName)'..." -ForegroundColor Magenta

            try {
                Start-Process -FilePath "pnputil.exe" -ArgumentList "/export-driver `"$infName`" `"$destPath`"" -Wait -NoNewWindow

                if (Get-ChildItem $destPath) {
                    Write-Host "  Export Complete! Driver saved to $destPath" -ForegroundColor Green
                }
                else {
                    Write-Host "  Export finished but folder is empty. Likely a built-in (Inbox) driver which cannot be exported." -ForegroundColor Yellow
                }
            }
            catch {
                Write-Host "  Failed to export: $_" -ForegroundColor Red
            }
        }
    }
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                  SYSTEM INFO MODULE                         ║
# ╚══════════════════════════════════════════════════════════════╝

function Get-SystemSnapshot {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║        SYSTEM INFO SNAPSHOT              ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan

    $hostname = $env:COMPUTERNAME
    Write-Host "`n  Hostname:       " -NoNewline; Write-Host $hostname -ForegroundColor Green

    $os = Get-CimInstance Win32_OperatingSystem
    Write-Host "  OS:             " -NoNewline; Write-Host "$($os.Caption) $($os.OSArchitecture)" -ForegroundColor Green
    Write-Host "  Build:          " -NoNewline; Write-Host $os.BuildNumber -ForegroundColor Green

    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    Write-Host "  CPU:            " -NoNewline; Write-Host "$($cpu.Name.Trim())" -ForegroundColor Green
    Write-Host "  Cores/Threads:  " -NoNewline; Write-Host "$($cpu.NumberOfCores) cores / $($cpu.NumberOfLogicalProcessors) threads" -ForegroundColor Green

    $totalRAM = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $freeRAM = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
    $usedRAM = [math]::Round($totalRAM - $freeRAM, 1)
    Write-Host "  RAM:            " -NoNewline; Write-Host "$usedRAM GB used / $totalRAM GB total" -ForegroundColor Green

    Write-Host "  Disks:" -ForegroundColor White
    $disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"
    foreach ($disk in $disks) {
        $totalGB = [math]::Round($disk.Size / 1GB, 1)
        $freeGB = [math]::Round($disk.FreeSpace / 1GB, 1)
        $usedPercent = [math]::Round((($totalGB - $freeGB) / $totalGB) * 100, 0)
        $color = if ($usedPercent -ge 90) { "Red" } elseif ($usedPercent -ge 75) { "Yellow" } else { "Green" }
        Write-Host "    $($disk.DeviceID)  " -NoNewline
        Write-Host "$freeGB GB free / $totalGB GB ($usedPercent% used)" -ForegroundColor $color
    }

    Write-Host "  Network:" -ForegroundColor White
    $adapters = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
        $_.IPAddress -ne '127.0.0.1' -and $_.PrefixOrigin -ne 'WellKnown'
    }
    foreach ($adapter in $adapters) {
        $ifAlias = $adapter.InterfaceAlias
        Write-Host "    ${ifAlias}:  " -NoNewline
        Write-Host $adapter.IPAddress -ForegroundColor Green
    }

    $compSys = Get-CimInstance Win32_ComputerSystem
    if ($compSys.PartOfDomain) {
        Write-Host "  Domain:         " -NoNewline; Write-Host $compSys.Domain -ForegroundColor Green
    }
    else {
        Write-Host "  Workgroup:      " -NoNewline; Write-Host $compSys.Workgroup -ForegroundColor Green
    }

    Write-Host "  Current User:   " -NoNewline; Write-Host "$env:USERDOMAIN\$env:USERNAME" -ForegroundColor Green

    $uptime = (Get-Date) - $os.LastBootUpTime
    $uptimeStr = "$($uptime.Days)d $($uptime.Hours)h $($uptime.Minutes)m"
    Write-Host "  Uptime:         " -NoNewline; Write-Host $uptimeStr -ForegroundColor Green
    Write-Host "  Last Boot:      " -NoNewline; Write-Host $os.LastBootUpTime.ToString("yyyy-MM-dd HH:mm") -ForegroundColor Green
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                 TEMP CLEANER MODULE                         ║
# ╚══════════════════════════════════════════════════════════════╝

function Clear-TempFiles {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║         TEMP FILE CLEANER                ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  This will safely clean temporary files." -ForegroundColor Gray
    Write-Host "  Only junk/cache files are removed - no system files." -ForegroundColor Gray
    Write-Host ""

    $targets = @(
        @{ Name = "User Temp"; Path = $env:TEMP }
        @{ Name = "Windows Temp"; Path = "$env:SystemRoot\Temp" }
        @{ Name = "Prefetch"; Path = "$env:SystemRoot\Prefetch" }
        @{ Name = "Windows Update"; Path = "$env:SystemRoot\SoftwareDistribution\Download" }
    )

    $userProfile = $env:USERPROFILE
    $browserCaches = @(
        @{ Name = "Chrome Cache"; Path = "$userProfile\AppData\Local\Google\Chrome\User Data\Default\Cache\Cache_Data" }
        @{ Name = "Edge Cache"; Path = "$userProfile\AppData\Local\Microsoft\Edge\User Data\Default\Cache\Cache_Data" }
        @{ Name = "Firefox Cache"; Path = "$userProfile\AppData\Local\Mozilla\Firefox\Profiles" }
    )

    Write-Host "  Targets:" -ForegroundColor White
    $totalSize = 0
    foreach ($t in $targets) {
        if (Test-Path $t.Path) {
            $size = (Get-ChildItem -Path $t.Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
            $sizeMB = [math]::Round($size / 1MB, 1)
            $totalSize += $size
            Write-Host "    [+] $($t.Name): $sizeMB MB" -ForegroundColor Yellow
        }
        else {
            Write-Host "    [-] $($t.Name): Not found" -ForegroundColor DarkGray
        }
    }

    foreach ($b in $browserCaches) {
        if ($b.Name -eq "Firefox Cache") {
            if (Test-Path $b.Path) {
                $ffCachePaths = Get-ChildItem -Path $b.Path -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName "cache2" }
                $ffSize = 0
                foreach ($cp in $ffCachePaths) {
                    if (Test-Path $cp) {
                        $s = (Get-ChildItem -Path $cp -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
                        $ffSize += $s
                    }
                }
                if ($ffSize -gt 0) {
                    $totalSize += $ffSize
                    Write-Host "    [+] Firefox Cache: $([math]::Round($ffSize / 1MB, 1)) MB" -ForegroundColor Yellow
                }
            }
        }
        else {
            if (Test-Path $b.Path) {
                $size = (Get-ChildItem -Path $b.Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
                $sizeMB = [math]::Round($size / 1MB, 1)
                $totalSize += $size
                Write-Host "    [+] $($b.Name): $sizeMB MB" -ForegroundColor Yellow
            }
        }
    }

    $totalMB = [math]::Round($totalSize / 1MB, 1)
    $totalGB = [math]::Round($totalSize / 1GB, 2)
    Write-Host ""
    if ($totalGB -ge 1) {
        Write-Host "  Total recoverable: ~$totalGB GB" -ForegroundColor Magenta
    }
    else {
        Write-Host "  Total recoverable: ~$totalMB MB" -ForegroundColor Magenta
    }

    Write-Host ""
    $confirm = Read-Host "  Proceed with cleanup? (Y/N)"
    if ($confirm -ne 'Y') {
        Write-Host "  Cancelled." -ForegroundColor Gray
        return
    }

    Write-Host ""
    $cleaned = 0
    $errors = 0
    $ConfirmPreference = 'None'

    foreach ($t in $targets) {
        if (Test-Path $t.Path) {
            Write-Host "  Cleaning $($t.Name)..." -NoNewline
            try {
                Get-ChildItem -Path $t.Path -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
                    try { Remove-Item $_.FullName -Force -Confirm:$false -ErrorAction Stop; $cleaned++ }
                    catch { $errors++ }
                }
                Get-ChildItem -Path $t.Path -Recurse -Directory -ErrorAction SilentlyContinue |
                Sort-Object { $_.FullName.Length } -Descending | ForEach-Object {
                    $children = Get-ChildItem -Path $_.FullName -Force -ErrorAction SilentlyContinue
                    if (-not $children) {
                        Remove-Item $_.FullName -Force -Confirm:$false -ErrorAction SilentlyContinue
                    }
                }
                Write-Host " Done" -ForegroundColor Green
            }
            catch {
                Write-Host " Partial (some files in use)" -ForegroundColor Yellow
            }
        }
    }

    foreach ($b in $browserCaches) {
        if ($b.Name -eq "Firefox Cache") {
            if (Test-Path $b.Path) {
                $ffCachePaths = Get-ChildItem -Path $b.Path -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName "cache2" }
                foreach ($cp in $ffCachePaths) {
                    if (Test-Path $cp) {
                        Write-Host "  Cleaning Firefox Cache..." -NoNewline
                        Get-ChildItem -Path $cp -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
                            try { Remove-Item $_.FullName -Force -Confirm:$false -ErrorAction Stop; $cleaned++ }
                            catch { $errors++ }
                        }
                        Write-Host " Done" -ForegroundColor Green
                    }
                }
            }
        }
        else {
            if (Test-Path $b.Path) {
                Write-Host "  Cleaning $($b.Name)..." -NoNewline
                Get-ChildItem -Path $b.Path -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
                    try { Remove-Item $_.FullName -Force -Confirm:$false -ErrorAction Stop; $cleaned++ }
                    catch { $errors++ }
                }
                Write-Host " Done" -ForegroundColor Green
            }
        }
    }

    Write-Host "  Emptying Recycle Bin..." -NoNewline
    try {
        Clear-RecycleBin -Force -Confirm:$false -ErrorAction Stop
        Write-Host " Done" -ForegroundColor Green
    }
    catch {
        Write-Host " Already empty or access denied" -ForegroundColor Yellow
    }

    Write-Host ""
    Write-Host "  ┌──────────────────────────────────────────┐" -ForegroundColor Cyan
    Write-Host "  │  Cleanup Complete!                       │" -ForegroundColor Green
    Write-Host "  │  Files removed: $($cleaned.ToString().PadRight(25)) │" -ForegroundColor White
    if ($errors -gt 0) {
        Write-Host "  │  Skipped (in use): $($errors.ToString().PadRight(21)) │" -ForegroundColor Yellow
    }
    Write-Host "  └──────────────────────────────────────────┘" -ForegroundColor Cyan
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                 NEW PC SETUP MODULE                         ║
# ╚══════════════════════════════════════════════════════════════╝

function Add-OfficeDesktopShortcuts {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║     OFFICE DESKTOP SHORTCUTS             ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan

    $desktop = [Environment]::GetFolderPath("CommonDesktopDirectory")

    $officeApps = @(
        @{ Name = "Word"; Exe = "WINWORD.EXE"; Icon = 0 }
        @{ Name = "Excel"; Exe = "EXCEL.EXE"; Icon = 0 }
        @{ Name = "PowerPoint"; Exe = "POWERPNT.EXE"; Icon = 0 }
    )

    $searchPaths = @(
        "${env:ProgramFiles}\Microsoft Office\root\Office16",
        "${env:ProgramFiles(x86)}\Microsoft Office\root\Office16",
        "${env:ProgramFiles}\Microsoft Office\root\Office15",
        "${env:ProgramFiles(x86)}\Microsoft Office\root\Office15"
    )

    $officePath = $null
    foreach ($p in $searchPaths) {
        if (Test-Path $p) {
            $officePath = $p
            break
        }
    }

    if (-not $officePath) {
        Write-Host "  Microsoft Office not found on this PC." -ForegroundColor Red
        return
    }

    Write-Host "  Office found: $officePath" -ForegroundColor Gray

    $WshShell = New-Object -ComObject WScript.Shell

    foreach ($app in $officeApps) {
        $exePath = Join-Path $officePath $app.Exe
        if (Test-Path $exePath) {
            $shortcutPath = Join-Path $desktop "$($app.Name).lnk"

            if (Test-Path $shortcutPath) {
                Write-Host "  [=] $($app.Name) shortcut already exists" -ForegroundColor DarkGray
            }
            else {
                $shortcut = $WshShell.CreateShortcut($shortcutPath)
                $shortcut.TargetPath = $exePath
                $shortcut.IconLocation = "$exePath,0"
                $shortcut.Save()
                Write-Host "  [+] $($app.Name) shortcut created" -ForegroundColor Green
            }
        }
        else {
            Write-Host "  [-] $($app.Name) not installed ($($app.Exe) not found)" -ForegroundColor Yellow
        }
    }

    Write-Host "  Done!" -ForegroundColor Green
}


function Install-ChromeAndSetDefaults {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║     CHROME + DEFAULT SETTINGS            ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan

    $chromePath = "${env:ProgramFiles}\Google\Chrome\Application\chrome.exe"
    $chromePath86 = "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe"
    $chromeInstalled = (Test-Path $chromePath) -or (Test-Path $chromePath86)

    if ($chromeInstalled) {
        Write-Host "  Google Chrome is already installed." -ForegroundColor Green
    }
    else {
        Write-Host "  Chrome not found. Downloading..." -ForegroundColor Yellow

        $downloadUrl = "https://dl.google.com/chrome/install/GoogleChromeStandaloneEnterprise64.msi"
        $msiPath = "$env:TEMP\ChromeInstaller.msi"

        try {
            Write-Host "  Downloading Chrome Enterprise installer..." -ForegroundColor Cyan
            Invoke-WebRequest -Uri $downloadUrl -OutFile $msiPath -UseBasicParsing

            Write-Host "  Installing Chrome silently..." -ForegroundColor Cyan
            Start-Process "msiexec.exe" -ArgumentList "/i `"$msiPath`" /qn /norestart" -Wait -NoNewWindow

            Remove-Item $msiPath -Force -ErrorAction SilentlyContinue

            if ((Test-Path $chromePath) -or (Test-Path $chromePath86)) {
                Write-Host "  Chrome installed successfully!" -ForegroundColor Green
            }
            else {
                Write-Host "  Chrome installation may have failed. Please install manually." -ForegroundColor Red
                return
            }
        }
        catch {
            Write-Host "  Download/install failed: $_" -ForegroundColor Red
            Write-Host "  Please install Chrome manually from google.com/chrome" -ForegroundColor Yellow
            return
        }
    }

    Write-Host ""
    Write-Host "  Setting Chrome as default for browser & PDF..." -ForegroundColor Cyan

    $xmlContent = @"
<?xml version="1.0" encoding="UTF-8"?>
<DefaultAssociations>
  <Association Identifier=".htm" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier=".html" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier=".pdf" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier="http" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
  <Association Identifier="https" ProgId="ChromeHTML" ApplicationName="Google Chrome" />
</DefaultAssociations>
"@

    $xmlPath = "$env:TEMP\ChromeDefaults.xml"
    try {
        $xmlContent | Out-File -FilePath $xmlPath -Encoding UTF8 -Force

        $dismResult = Start-Process "dism.exe" -ArgumentList "/online /Import-DefaultAppAssociations:`"$xmlPath`"" -Wait -NoNewWindow -PassThru

        Remove-Item $xmlPath -Force -ErrorAction SilentlyContinue

        if ($dismResult.ExitCode -eq 0) {
            Write-Host "  [+] Default associations set successfully!" -ForegroundColor Green
            Write-Host "      .htm  -> Chrome" -ForegroundColor Gray
            Write-Host "      .html -> Chrome" -ForegroundColor Gray
            Write-Host "      .pdf  -> Chrome" -ForegroundColor Gray
            Write-Host "      http  -> Chrome" -ForegroundColor Gray
            Write-Host "      https -> Chrome" -ForegroundColor Gray
            Write-Host ""
            Write-Host "  NOTE: Defaults apply on next user login." -ForegroundColor Yellow
        }
        else {
            Write-Host "  DISM returned exit code: $($dismResult.ExitCode)" -ForegroundColor Red
            Write-Host "  Falling back to Settings..." -ForegroundColor Yellow
            Start-Process "ms-settings:defaultapps"
            Write-Host "  >> Please set Chrome as default manually in Settings." -ForegroundColor Magenta
            Read-Host "  Press Enter when done"
        }
    }
    catch {
        Write-Host "  Failed to set defaults: $_" -ForegroundColor Red
        Write-Host "  Opening Settings as fallback..." -ForegroundColor Yellow
        Start-Process "ms-settings:defaultapps"
        Read-Host "  Press Enter when done"
    }

    Write-Host "  Chrome setup complete." -ForegroundColor Green
}


function Add-AzerbaijaniKeyboard {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║     ADD AZERBAIJANI KEYBOARD             ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan

    try {
        $currentLangs = Get-WinUserLanguageList

        $azLang = $currentLangs | Where-Object { $_.LanguageTag -like "az*" }

        if ($azLang) {
            Write-Host "  Azerbaijani keyboard is already installed." -ForegroundColor Green
            Write-Host "  Language: $($azLang.LanguageTag)" -ForegroundColor Gray
        }
        else {
            Write-Host "  Adding Azerbaijani (Latin) keyboard..." -ForegroundColor Cyan

            $currentLangs.Add( (New-WinUserLanguageList "az-Latn-AZ")[0] )
            Set-WinUserLanguageList $currentLangs -Force

            Write-Host "  Azerbaijani keyboard added successfully!" -ForegroundColor Green
            Write-Host "  Use Win+Space to switch between keyboards." -ForegroundColor Gray
        }

        Write-Host "`n  Current keyboards:" -ForegroundColor White
        $updatedLangs = Get-WinUserLanguageList
        foreach ($lang in $updatedLangs) {
            Write-Host "    - $($lang.LocalizedName) ($($lang.LanguageTag))" -ForegroundColor Gray
        }
    }
    catch {
        Write-Host "  Failed to add keyboard: $_" -ForegroundColor Red
    }

    Write-Host ""
    Write-Host "  Done!" -ForegroundColor Green
}


function Start-NewPCSetup {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║        NEW PC QUICK SETUP                ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  This will run ALL setup steps:" -ForegroundColor White
    Write-Host "    1. Create Word/Excel/PowerPoint desktop shortcuts" -ForegroundColor Gray
    Write-Host "    2. Install Chrome + set defaults (browser & PDF)" -ForegroundColor Gray
    Write-Host "    3. Add Azerbaijani keyboard" -ForegroundColor Gray
    Write-Host ""

    $confirm = Read-Host "  Run all steps? (Y/N)"
    if ($confirm -ne 'Y') {
        Write-Host "  Cancelled." -ForegroundColor Gray
        return
    }

    Add-OfficeDesktopShortcuts
    Install-ChromeAndSetDefaults
    Add-AzerbaijaniKeyboard

    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Green
    Write-Host "  ║     NEW PC SETUP COMPLETE!               ║" -ForegroundColor Green
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Green
}

# ╔══════════════════════════════════════════════════════════════╗
# ║              STARTUP MANAGER MODULE                         ║
# ╚══════════════════════════════════════════════════════════════╝

function Get-StartupList {
    $startups = @()

    $paths = @(
        "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup",
        "$env:ALLUSERSPROFILE\Microsoft\Windows\Start Menu\Programs\Startup"
    )
    foreach ($path in $paths) {
        if (Test-Path $path) {
            Get-ChildItem -Path $path -File -ErrorAction SilentlyContinue | ForEach-Object {
                $startups += [PSCustomObject]@{
                    Name     = $_.Name
                    Location = "Folder"
                    Path     = $_.FullName
                    Status   = "Enabled"
                    Impact   = "Medium"
                    Obj      = $_
                }
            }
        }
    }

    $regPaths = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"
    )

    foreach ($rp in $regPaths) {
        if (Test-Path $rp) {
            Get-Item -Path $rp -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Property | ForEach-Object {
                $val = (Get-ItemProperty -Path $rp).$_
                $startups += [PSCustomObject]@{
                    Name     = $_
                    Location = "Registry"
                    Path     = $val
                    Status   = "Enabled"
                    Impact   = "Unknown"
                    Obj      = $null
                }
            }
        }
    }

    foreach ($s in $startups) {
        if ($s.Name -match "OneDrive|Teams|Steam|Discord|Spotify|Skype|Cortana|Edge") { $s.Impact = "High" }
        elseif ($s.Name -match "Realtek|Intel|NVIDIA|Sound|Audio|Security|Defender|Antivirus") { $s.Impact = "Low (Critical)" }
        else { $s.Impact = "Medium" }
    }

    return $startups
}

function Show-StartupManager {
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║       SMART STARTUP MANAGER              ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan

    $list = Get-StartupList

    Write-Host "`n  Found $($list.Count) startup items:" -ForegroundColor White
    $i = 1
    foreach ($item in $list) {
        $color = if ($item.Impact -eq "High") { "Red" }
        elseif ($item.Impact -eq "Low (Critical)") { "Green" }
        else { "Yellow" }

        Write-Host "  [$i] $($item.Name.PadRight(25)) " -NoNewline -ForegroundColor Cyan
        Write-Host "Status: $($item.Status.PadRight(10)) " -NoNewline -ForegroundColor White
        Write-Host "Impact: $($item.Impact)" -ForegroundColor $color
        $i++
    }

    Write-Host "`n  Options:"
    Write-Host "  [O] Optimize (Show recommendations)"
    Write-Host "  [B] Back"

    $choice = Read-Host "`n  Selection"

    switch ($choice) {
        "O" {
            Write-Host "`n  RECOMMENDATIONS:" -ForegroundColor Cyan
            $high = $list | Where-Object { $_.Impact -eq "High" }
            if ($high) {
                Write-Host "  Consider disabling these High Impact items via Task Manager:" -ForegroundColor Yellow
                foreach ($h in $high) { Write-Host "    - $($h.Name)" }
            }
            else {
                Write-Host "  No high impact startups found." -ForegroundColor Green
            }
            Write-Host "`n  (For safety, use Task Manager > Startup tab to disable items.)" -ForegroundColor Gray
            Pause
        }
        "B" { return }
        default { Write-Host "  Invalid." -ForegroundColor Red; Start-Sleep 1 }
    }
}

# ╔══════════════════════════════════════════════════════════════╗
# ║               DISK ANALYZER MODULE                          ║
# ╚══════════════════════════════════════════════════════════════╝

function Get-DiskUsageSummary {
    param (
        [string]$Path = "C:\Users",
        [int]$TopCount = 20
    )

    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "  ║        DISK SPACE ANALYZER               ║" -ForegroundColor Cyan
    Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Scanning '$Path' for heavy files..." -ForegroundColor Gray
    Write-Host "  (This may take a minute depending on disk speed)" -ForegroundColor Yellow
    Write-Host ""

    if (-not (Test-Path $Path)) {
        Write-Host "  Path not found: $Path" -ForegroundColor Red
        return $null
    }

    $files = Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue
    $totalSize = ($files | Measure-Object -Property Length -Sum).Sum
    $totalGB = [math]::Round($totalSize / 1GB, 2)

    Write-Host "  Total Size Scanned: $totalGB GB" -ForegroundColor White
    Write-Host ""

    Write-Host "  --- TOP 20 LARGEST FILES ---" -ForegroundColor Cyan
    $largeFiles = $files | Sort-Object Length -Descending | Select-Object -First $TopCount

    $i = 1
    foreach ($file in $largeFiles) {
        $sizeMB = [math]::Round($file.Length / 1MB, 0)
        $color = if ($sizeMB -gt 1024) { "Red" } else { "Yellow" }
        $displaySize = if ($sizeMB -gt 1024) { "$([math]::Round($sizeMB/1024, 2)) GB" } else { "$sizeMB MB" }

        Write-Host "  [$i] $displaySize " -NoNewline -ForegroundColor $color
        Write-Host $file.Name -NoNewline
        Write-Host " ($($file.DirectoryName))" -ForegroundColor Gray
        $i++
    }

    Write-Host "`n  --- STORAGE BY FILE TYPE ---" -ForegroundColor Cyan
    $files | Group-Object Extension | Sort-Object @{Expression = { ($_.Group | Measure-Object -Property Length -Sum).Sum } } -Descending | Select-Object -First 5 | ForEach-Object {
        $extTotal = ($_.Group | Measure-Object -Property Length -Sum).Sum
        $extGB = [math]::Round($extTotal / 1GB, 2)
        $extMB = [math]::Round($extTotal / 1MB, 0)
        $display = if ($extGB -ge 1) { "$extGB GB" } else { "$extMB MB" }
        $name = if ($_.Name) { $_.Name } else { "(No Ext)" }
        Write-Host "  $($name.PadRight(8)) : $display" -ForegroundColor Gray
    }

    return $largeFiles
}

function Remove-LargeFile {
    param ($FileList)

    if (-not $FileList) {
        Write-Host "  No files to delete. Run a scan first." -ForegroundColor Red
        return
    }

    $id = Read-Host "`n  Enter number to DELETE (0 to cancel)"
    if ($id -match "^\d+$" -and $id -gt 0 -and $id -le $FileList.Count) {
        $file = $FileList[$id - 1]

        Write-Host "`n  TARGET: " -NoNewline -ForegroundColor Red
        Write-Host $file.FullName -ForegroundColor White
        Write-Host "  SIZE:   " -NoNewline
        Write-Host "$([math]::Round($file.Length / 1MB, 0)) MB" -ForegroundColor Yellow

        $c1 = Read-Host "`n  [1/2] Are you sure you want to delete this file? (Y/N)"
        if ($c1 -ne 'Y') { return }

        $c2 = Read-Host "  [2/2] DANGER: Type 'DELETE' to verify permanent deletion"
        if ($c2 -eq 'DELETE') {
            try {
                if (Test-Path $file.FullName) {
                    Remove-Item -Path $file.FullName -Force -Confirm:$false -ErrorAction Stop

                    if (-not (Test-Path $file.FullName)) {
                        Write-Host "  File deleted successfully." -ForegroundColor Green
                    }
                    else {
                        Write-Host "  Failed to delete file (Unknown reason)." -ForegroundColor Red
                    }
                }
                else {
                    Write-Host "  File no longer exists." -ForegroundColor Yellow
                }
            }
            catch {
                Write-Host "  Error deleting: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
        else {
            Write-Host "  Cancelled (Verification failed)." -ForegroundColor Gray
        }
    }
}

function Start-DiskAnalysis {
    $lastScan = $null

    while ($true) {
        Write-Host ""
        Write-Host "  ╔══════════════════════════════════════════╗" -ForegroundColor Cyan
        Write-Host "  ║       DISK ANALYZER MENU                 ║" -ForegroundColor Cyan
        Write-Host "  ╚══════════════════════════════════════════╝" -ForegroundColor Cyan
        Write-Host "  1. Scan Users Directory (C:\Users)"
        Write-Host "  2. Scan Program Files"
        Write-Host "  3. Scan Entire C: Drive (Slow!)"
        Write-Host "  4. Scan Custom Path"
        if ($lastScan) {
            Write-Host "  D. Delete a File (From last scan)" -ForegroundColor Red
        }
        Write-Host "  B. Back"

        $choice = Read-Host "`n  Select action"

        switch ($choice) {
            "1" { $lastScan = Get-DiskUsageSummary -Path "C:\Users" }
            "2" { $lastScan = Get-DiskUsageSummary -Path "$env:ProgramFiles" }
            "3" { $lastScan = Get-DiskUsageSummary -Path "C:\" }
            "4" {
                $p = Read-Host "  Enter path (e.g. D:\Backups)"
                $lastScan = Get-DiskUsageSummary -Path $p
            }
            "D" {
                if ($lastScan) { Remove-LargeFile -FileList $lastScan }
                else { Write-Host "  Scan first." -ForegroundColor Yellow }
            }
            "B" { return }
            default { Write-Host "  Invalid selection." -ForegroundColor Red }
        }
    }
}

# ╔══════════════════════════════════════════════════════════════╗
# ║                     MAIN MENU                               ║
# ╚══════════════════════════════════════════════════════════════╝

while ($true) {
    Show-Menu -Title "MAIN MENU" -Options @{
        "1" = "Antivirus Management"
        "2" = "Network Tools"
        "3" = "Game Management"
        "4" = "Driver Management"
        "5" = "System Info Snapshot"
        "6" = "Temp File Cleaner"
        "7" = "New PC Setup"
        "8" = "Smart Startup Manager"
        "9" = "Disk Space Analyzer"
    }

    $choice = Get-UserChoice

    switch ($choice) {
        "1" {
            Show-Menu -Title "ANTIVIRUS MANAGEMENT" -Options @{
                "1" = "Show Status"
                "2" = "Uninstall Antivirus"
                "B" = "Back"
            }
            $avChoice = Get-UserChoice
            switch ($avChoice) {
                "1" { Get-AntivirusStatus; Pause }
                "2" { Uninstall-Antivirus; Pause }
                "B" { continue }
            }
        }
        "2" {
            Show-Menu -Title "NETWORK TOOLS" -Options @{
                "1" = "Flush DNS"
                "2" = "Reset Network (Requires Reboot)"
                "B" = "Back"
            }
            $netChoice = Get-UserChoice
            switch ($netChoice) {
                "1" { Clear-DNSCache }
                "2" { Reset-Network }
                "B" { continue }
            }
        }
        "3" {
            Show-Menu -Title "GAME MANAGEMENT" -Options @{
                "1" = "List & Uninstall Games"
                "B" = "Back"
            }
            $gameChoice = Get-UserChoice
            switch ($gameChoice) {
                "1" { Uninstall-Game; Pause }
                "B" { continue }
            }
        }
        "4" {
            Show-Menu -Title "DRIVER MANAGEMENT" -Options @{
                "1" = "Show Driver Count"
                "2" = "Backup ALL Drivers (Export)"
                "3" = "Backup Specific Driver"
                "4" = "Mass Install Drivers (Import)"
                "B" = "Back"
            }
            $drvChoice = Get-UserChoice
            switch ($drvChoice) {
                "1" { Get-DriverInfo; Pause }
                "2" { Export-Drivers; Pause }
                "3" { Export-SpecificDriver; Pause }
                "4" { Install-Drivers; Pause }
                "B" { continue }
            }
        }
        "5" {
            Get-SystemSnapshot; Pause
        }
        "6" {
            Clear-TempFiles; Pause
        }
        "7" {
            Show-Menu -Title "NEW PC SETUP" -Options @{
                "1" = "Run ALL Setup Steps"
                "2" = "Office Desktop Shortcuts Only"
                "3" = "Install Chrome + Set Defaults"
                "4" = "Add Azerbaijani Keyboard Only"
                "B" = "Back"
            }
            $setupChoice = Get-UserChoice
            switch ($setupChoice) {
                "1" { Start-NewPCSetup; Pause }
                "2" { Add-OfficeDesktopShortcuts; Pause }
                "3" { Install-ChromeAndSetDefaults; Pause }
                "4" { Add-AzerbaijaniKeyboard; Pause }
                "B" { continue }
            }
        }
        "8" {
            Show-StartupManager; Pause
        }
        "9" {
            Start-DiskAnalysis; Pause
        }
        "Q" { 
            Write-Host "`n  Goodbye! 👋" -ForegroundColor Cyan
            Start-Sleep -Seconds 1
            exit 
        }
        default { Write-Host "  Invalid selection" -ForegroundColor Red; Start-Sleep -Seconds 1 }
    }
}
