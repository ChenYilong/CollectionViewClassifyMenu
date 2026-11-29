<#
.SYNOPSIS
Release RAM on a Windows development PC. Guide: docs/Release-RAM.md

.DESCRIPTION
1. Closes Obsidian, Android Studio, Google Chrome and Microsoft Edge (asks first, forces after a few seconds).
2. Closes every File Explorer window and restarts Explorer.
3. Shuts down inactive Android and HarmonyOS emulators. An emulator is ACTIVE, and kept, when you list it in
   -KeepAndroidPort / -KeepHarmony, when an adb or hdc client is attached to it, or when the shared test lock file
   (-LockFile) says its platform is in use. -CloseActiveEmulators ignores the last two checks.
4. Optionally force-restarts the emulator you are about to use (-RestartAndroidPort or -RestartHarmony).

Run with -DryRun first: it only prints what it would do.

.EXAMPLE
.\release-ram.ps1 -DryRun
.EXAMPLE
.\release-ram.ps1 -RestartAndroidPort 5582 -RestartAvd Pixel_API_35
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$SkipApps,
    [switch]$SkipExplorer,
    [switch]$SkipEmulators,
    # Console ports of Android emulators to keep, comma separated: -KeepAndroidPort "5554,5556"
    [string]$KeepAndroidPort = '',
    # HarmonyOS virtual device names to keep, comma separated.
    [string]$KeepHarmony = '',
    [switch]$CloseActiveEmulators,
    [string]$LockFile = 'C:\w\heavy.lock',
    # Force-restart this Android instance afterwards (start it if it is not running; then -RestartAvd is required).
    [int]$RestartAndroidPort = 0,
    [string]$RestartAvd = '',
    [string]$RestartEmulatorArgs = '',
    # Force-restart this HarmonyOS virtual device afterwards.
    [string]$RestartHarmony = ''
)

$ErrorActionPreference = 'Stop'
$helper = Join-Path $PSScriptRoot 'scripts\release-ram\restart-emulator.ps1'
$failures = @()

function Say([string]$Text) { Write-Host ("[release-ram] " + $Text) }
function Get-FreeGB { [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1) }

function Close-App([string]$Label, [string[]]$ProcessNames, [string]$PathPattern = '*') {
    $found = @(Get-Process -Name $ProcessNames -ErrorAction SilentlyContinue | Where-Object { $PathPattern -eq '*' -or $_.Path -like $PathPattern })
    if (-not $found.Count) { Say "$Label is not running"; return }
    if ($DryRun) { Say "dry run: would close $Label ($($found.Count) processes)"; return }
    foreach ($process in $found) { if ($process.MainWindowHandle -ne 0) { $null = $process.CloseMainWindow() } }
    Start-Sleep -Seconds 6
    $left = @($found | Where-Object { Get-Process -Id $_.Id -ErrorAction SilentlyContinue })
    foreach ($process in $left) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 1
    $still = @($found | Where-Object { Get-Process -Id $_.Id -ErrorAction SilentlyContinue })
    if ($still.Count) { Say "$Label : $($still.Count) processes could not be stopped"; $script:failures += $Label }
    else { Say "$Label closed ($($found.Count) processes, $($left.Count) forced)" }
}

function Restart-Explorer {
    $shell = New-Object -ComObject Shell.Application
    $windows = @($shell.Windows() | Where-Object { $_.FullName -like '*\explorer.exe' })
    if ($DryRun) { Say "dry run: would close $($windows.Count) File Explorer windows and restart Explorer"; return }
    foreach ($window in $windows) { try { $window.Quit() } catch { } }
    Start-Sleep -Seconds 1
    Get-Process -Name explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    # Windows usually starts the shell again by itself. Start it only when it did not, so no extra window opens.
    $deadline = (Get-Date).AddSeconds(8)
    while (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
    Say "closed $($windows.Count) File Explorer windows and restarted Explorer"
}

# Platforms the shared lock says are in use right now ('android', 'harmony').
function Get-LockedPlatforms {
    if (-not (Test-Path $LockFile)) { return @() }
    $text = (Get-Content -LiteralPath $LockFile -Raw -ErrorAction SilentlyContinue) + ''
    Say "shared lock $LockFile is held: $($text.Trim())"
    $platforms = @()
    if ($text -match '(?i)android') { $platforms += 'android' }
    if ($text -match '(?i)harmony|ohos') { $platforms += 'harmony' }
    if (-not $platforms.Count -and $text -match '(?i)emulator|simulator') { $platforms = @('android', 'harmony') }
    return $platforms
}

function Close-InactiveEmulators {
    $keepPorts = @($KeepAndroidPort -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } | ForEach-Object { [int]$_ })
    if ($RestartAndroidPort) { $keepPorts += $RestartAndroidPort }
    $keepNames = @($KeepHarmony -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if ($RestartHarmony) { $keepNames += $RestartHarmony }
    $locked = @(Get-LockedPlatforms)
    $all = @(Get-CimInstance Win32_Process)

    $android = @($all | Where-Object { $_.Name -like 'qemu-system*' -and $_.CommandLine -match '(?:\s-avd\s|\s@)' })
    if (-not $android.Count) { Say 'no Android emulator is running' }
    foreach ($process in $android) {
        $port = Get-NetTCPConnection -State Listen -OwningProcess $process.ProcessId -ErrorAction SilentlyContinue |
            ForEach-Object { [int]$_.LocalPort } | Where-Object { $_ -ge 5554 -and $_ -le 5682 -and ($_ % 2) -eq 0 } |
            Sort-Object | Select-Object -First 1
        if (-not $port) { Say "Android PID $($process.ProcessId): no console port (still starting or frozen); left running. Use restart-emulator.ps1 -Avd."; continue }
        $serial = "emulator-$port"
        $reason = ''
        if ($keepPorts -contains $port) { $reason = 'you asked to keep it' }
        elseif (-not $CloseActiveEmulators) {
            $client = $all | Where-Object { $_.Name -ne 'qemu-system-x86_64.exe' -and $_.Name -ne 'emulator.exe' -and $_.ProcessId -ne $PID -and $_.CommandLine -match "$serial(\s|""|'|$)" } | Select-Object -First 1
            if ($client) { $reason = "a client is attached ($($client.Name), PID $($client.ProcessId))" }
            elseif ($locked -contains 'android') { $reason = 'the shared lock says Android is in use' }
        }
        if ($reason) { Say "keeping $serial : $reason"; continue }
        Say "$serial is inactive: shutting it down"
        try { & $helper -Platform android -Port $port -StopOnly -DryRun:$DryRun } catch { Say $_.Exception.Message; $script:failures += $serial }
    }

    $harmony = @($all | Where-Object { $_.Name -eq 'Emulator.exe' -and $_.ExecutablePath -like '*Huawei*' })
    if (-not $harmony.Count) { Say 'no HarmonyOS emulator is running' }
    foreach ($process in $harmony) {
        if ($process.CommandLine -notmatch '-(?:hvd|start)\s+(?:"([^"]+)"|(\S+))') { continue }
        $name = $Matches[1] + $Matches[2]
        $reason = ''
        if ($keepNames -contains $name) { $reason = 'you asked to keep it' }
        elseif (-not $CloseActiveEmulators) {
            $client = $all | Where-Object { $_.Name -eq 'hdc.exe' -and $_.CommandLine -match '\s-t\s' } | Select-Object -First 1
            if ($client) { $reason = "an hdc client is attached (PID $($client.ProcessId))" }
            elseif ($locked -contains 'harmony') { $reason = 'the shared lock says HarmonyOS is in use' }
        }
        if ($reason) { Say "keeping HarmonyOS '$name' : $reason"; continue }
        Say "HarmonyOS '$name' is inactive: shutting it down"
        try { & $helper -Platform harmony -Name $name -StopOnly -DryRun:$DryRun } catch { Say $_.Exception.Message; $script:failures += $name }
    }
}

Say "free RAM before: $(Get-FreeGB) GB$(if ($DryRun) { ' (dry run: nothing is changed)' })"

if (-not $SkipApps) {
    Close-App 'Obsidian' @('Obsidian')
    Close-App 'Android Studio' @('studio64', 'studio')  '*Android*Studio*'
    Close-App 'Google Chrome' @('chrome') '*\Google\Chrome*\Application\chrome.exe'
    # Only the Edge browser. msedgewebview2.exe belongs to other apps and is left alone.
    Close-App 'Microsoft Edge' @('msedge') '*\Microsoft\Edge*\Application\msedge.exe'
}
if (-not $SkipExplorer) { Restart-Explorer }
if (-not $SkipEmulators) { Close-InactiveEmulators }

if ($RestartAndroidPort) {
    try { & $helper -Platform android -Port $RestartAndroidPort -Avd $RestartAvd -EmulatorArgs $RestartEmulatorArgs -DryRun:$DryRun }
    catch { Say $_.Exception.Message; $failures += "restart emulator-$RestartAndroidPort" }
}
if ($RestartHarmony) {
    try { & $helper -Platform harmony -Name $RestartHarmony -DryRun:$DryRun }
    catch { Say $_.Exception.Message; $failures += "restart $RestartHarmony" }
}

Say "free RAM after: $(Get-FreeGB) GB"
if ($failures.Count) { Say "FAILED: $($failures -join ', ')"; exit 1 }
Say 'done'
