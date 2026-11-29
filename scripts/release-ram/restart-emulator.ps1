<#
.SYNOPSIS
Force-restarts (or stops) ONE Android or HarmonyOS emulator on Windows, even while it is busy or frozen.

.DESCRIPTION
Android: the instance is found by its console port, so another instance of the same AVD (for example one another
developer or session is using) is not touched. Steps: ask it to quit (adb emu kill), force-kill its process tree if it
is still alive, end the adb client processes that hold it, remove stale AVD lock files (only when no other instance of
that AVD runs), start it again with its previous arguments and wait until Android has booted.

HarmonyOS: the instance is found by its name. Same idea: Emulator.exe -stop, then force-kill, then start and wait for hdc.

.EXAMPLE
.\restart-emulator.ps1 -Platform android -Port 5582 -Avd Pixel_API_35
.EXAMPLE
.\restart-emulator.ps1 -Platform harmony -Name "Mate 70 Pro"
#>
[CmdletBinding()]
param(
    [ValidateSet('android', 'harmony')] [string]$Platform = 'android',
    # Android: console port of the instance (5554, 5556, ...; the adb serial is emulator-<port>).
    [int]$Port = 0,
    # Android: AVD name. Needed when the instance is not running. Without -Port, every instance of it is stopped.
    [string]$Avd = '',
    # Android: replaces the arguments after "-avd <name> -port <port>". Empty: reuse the previous arguments.
    [string]$EmulatorArgs = '',
    # HarmonyOS: the virtual device name.
    [string]$Name = '',
    [switch]$StopOnly,
    [switch]$DryRun,
    [int]$BootTimeoutSec = 420
)

$ErrorActionPreference = 'Stop'

function Say([string]$Text) { Write-Host ("[restart-emulator] " + $Text) }

function Get-Proc([int]$Id) { Get-CimInstance Win32_Process -Filter "ProcessId=$Id" -ErrorAction SilentlyContinue }

# Runs a console tool with a time limit, so a frozen emulator cannot hang this script.
function Invoke-Timed([string]$Exe, [string]$Arguments, [int]$TimeoutSec = 10) {
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $Exe
    $info.Arguments = $Arguments
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($info)
    $out = $process.StandardOutput.ReadToEndAsync()
    $null = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit($TimeoutSec * 1000)) {
        try { $process.Kill() } catch { }
        return $null
    }
    if ($out.Wait(2000)) { return $out.Result.Trim() }
    return ''
}

function Stop-Tree([int]$Id) {
    if (Get-Proc $Id) { $null = Invoke-Timed 'taskkill.exe' "/F /T /PID $Id" 20 }
}

function Wait-Gone([int[]]$Ids, [int]$Seconds) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    do {
        $alive = @($Ids | Where-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue })
        if ($alive.Count -eq 0) { return @() }
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)
    return $alive
}

# The part of a command line after the program path.
function Get-Arguments([string]$CommandLine) {
    if ($CommandLine -match '^\s*"[^"]*"\s*(.*)$') { return $Matches[1].Trim() }
    if ($CommandLine -match '^\s*\S+\s*(.*)$') { return $Matches[1].Trim() }
    return ''
}

# Starts a program that keeps running after this script. Start-Process without redirection does not hand this script's
# output pipe to the child, so a caller that captures the output (CI, an agent, Tee-Object) is not left waiting for as
# long as the emulator runs. cmd.exe writes the log.
function Start-Detached([string]$Exe, [string]$Arguments, [string]$Log) {
    $line = '/s /c ""{0}" {1} > "{2}" 2>&1"' -f $Exe, $Arguments, $Log
    return Start-Process -FilePath $env:ComSpec -ArgumentList $line -PassThru -WindowStyle Hidden
}

# ---------------------------------------------------------------- Android
function Get-AndroidSdk {
    foreach ($candidate in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\Sdk'), 'C:\Android\Sdk')) {
        if ($candidate -and (Test-Path (Join-Path $candidate 'emulator\emulator.exe'))) { return $candidate }
    }
    throw 'Android SDK with emulator\emulator.exe not found. Set ANDROID_HOME.'
}

function Get-AvdName([string]$CommandLine) {
    if ($CommandLine -match '(?:^|\s)(?:-avd\s+|@)(?:"([^"]+)"|(\S+))') { return ($Matches[1] + $Matches[2]) }
    return ''
}

function Get-QemuProcesses { @(Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'qemu-system*' -and (Get-AvdName $_.CommandLine) }) }

function Get-ListenPorts([int]$Id) {
    @(Get-NetTCPConnection -State Listen -OwningProcess $Id -ErrorAction SilentlyContinue | ForEach-Object { [int]$_.LocalPort })
}

# The console port of a running qemu process: the lowest even port it listens on in the emulator range.
function Get-ConsolePort([int]$Id) {
    $ports = @(Get-ListenPorts $Id | Where-Object { $_ -ge 5554 -and $_ -le 5682 -and ($_ % 2) -eq 0 } | Sort-Object)
    if ($ports.Count) { return $ports[0] }
    return 0
}

function Restart-Android {
    $sdk = Get-AndroidSdk
    $adb = Join-Path $sdk 'platform-tools\adb.exe'
    $emulatorExe = Join-Path $sdk 'emulator\emulator.exe'
    if (-not $Port -and -not $Avd) { throw 'Android needs -Port or -Avd.' }

    # 1. Find the processes of the target instance.
    $qemu = @()
    if ($Port) {
        $owners = @(Get-NetTCPConnection -State Listen -LocalPort $Port, ($Port + 1) -ErrorAction SilentlyContinue |
                ForEach-Object { $_.OwningProcess } | Sort-Object -Unique)
        foreach ($owner in $owners) {
            $process = Get-Proc $owner
            if ($process.Name -notlike 'qemu-system*' -and $process.Name -ne 'emulator.exe') {
                throw "Port $Port is held by $($process.Name) (PID $owner), which is not an emulator. Nothing was stopped."
            }
            $qemu += $process
        }
        # A frozen or half-started instance may not listen yet: match its arguments too.
        $qemu += @(Get-CimInstance Win32_Process | Where-Object {
                ($_.Name -like 'qemu-system*' -or $_.Name -eq 'emulator.exe') -and $_.CommandLine -match "\s-port\s+$Port(\s|$)" })
    } else {
        $qemu = @(Get-QemuProcesses | Where-Object { (Get-AvdName $_.CommandLine) -eq $Avd })
    }
    $qemu = @($qemu | Sort-Object ProcessId -Unique)

    $targets = @()
    foreach ($process in $qemu) {
        $targets += [int]$process.ProcessId
        $parent = Get-Proc $process.ParentProcessId
        if ($parent -and $parent.Name -eq 'emulator.exe') { $targets += [int]$parent.ProcessId }
    }
    $targets = @($targets | Sort-Object -Unique)

    $previousArgs = ''
    $consolePort = $Port
    if ($qemu.Count) {
        $main = $qemu | Where-Object { $_.Name -like 'qemu-system*' } | Select-Object -First 1
        if (-not $main) { $main = $qemu[0] }
        $found = Get-AvdName $main.CommandLine
        if ($Avd -and $found -and $found -ne $Avd) { throw "emulator-$Port runs AVD '$found', not '$Avd'. Nothing was stopped." }
        if (-not $Avd) { $script:Avd = $found; $Avd = $found }
        $previousArgs = Get-Arguments $main.CommandLine
        if (-not $consolePort) { $consolePort = Get-ConsolePort ([int]$main.ProcessId) }
        Say "target: emulator-$consolePort AVD '$Avd', PIDs $($targets -join ', ')"
    } else {
        Say 'the target is not running'
        if ($StopOnly) { return }
        if (-not $Avd) { throw 'Not running: give -Avd to start it.' }
    }
    if (-not $consolePort) { $consolePort = 5554 }
    $serial = "emulator-$consolePort"

    if ($DryRun) { Say "dry run: would stop PIDs [$($targets -join ', ')]$(if (-not $StopOnly) { " and start '$Avd' on port $consolePort" })"; return }

    # 2. Ask politely, then force.
    if ($targets.Count) {
        if ($null -eq (Invoke-Timed $adb "-s $serial emu kill" 10)) { Say 'adb emu kill timed out' }
        $alive = @(Wait-Gone $targets 15)
        if ($alive.Count) {
            Say "still alive after adb emu kill: forcing PIDs $($alive -join ', ')"
            foreach ($id in $alive) { Stop-Tree $id }
            $alive = @(Wait-Gone $targets 30)
            if ($alive.Count) { throw "Could not stop PIDs $($alive -join ', '). Run this in an elevated PowerShell." }
        }
        Say 'emulator processes stopped'
    }

    # 3. End the adb clients that were holding this serial (adb shell, logcat, instrumentation). The adb server stays.
    $holders = @(Get-CimInstance Win32_Process -Filter "Name='adb.exe'" | Where-Object { $_.CommandLine -match "-s\s+$serial(\s|$)" })
    foreach ($holder in $holders) { Say "ending adb client PID $($holder.ProcessId) that held $serial"; Stop-Tree $holder.ProcessId }

    # 4. Stale lock files, only when no other instance of this AVD is running.
    $others = @(Get-QemuProcesses | Where-Object { (Get-AvdName $_.CommandLine) -eq $Avd })
    if (-not $others.Count) {
        $avdHome = if ($env:ANDROID_AVD_HOME) { $env:ANDROID_AVD_HOME } else { Join-Path $env:USERPROFILE '.android\avd' }
        $avdDir = Join-Path $avdHome "$Avd.avd"
        $iniPath = Join-Path $avdHome "$Avd.ini"
        if (Test-Path $iniPath) {
            $line = Get-Content $iniPath | Where-Object { $_ -match '^path=' } | Select-Object -First 1
            if ($line) { $avdDir = $line.Substring(5) }
        }
        Get-ChildItem -Path $avdDir -Filter '*.lock' -Force -ErrorAction SilentlyContinue | ForEach-Object {
            Say "removing stale lock $($_.Name)"
            Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    } else {
        Say "another instance of '$Avd' is running (PID $(($others | ForEach-Object { $_.ProcessId }) -join ', ')); its lock files are left alone"
    }

    if ($StopOnly) { Say "STOPPED $serial"; return }

    # 5. Start again.
    if ($EmulatorArgs) {
        $arguments = "-avd $Avd -port $consolePort $EmulatorArgs"
    } elseif ($previousArgs) {
        $arguments = ($previousArgs -replace '(^|\s)-ports?\s+\S+', '').Trim() + " -port $consolePort"
    } else {
        $arguments = "-avd $Avd -port $consolePort -no-snapshot-load"
    }
    if ($others.Count -and $arguments -notmatch '(^|\s)-read-only(\s|$)') {
        Say 'adding -read-only: a second instance of a running AVD needs it'
        $arguments += ' -read-only'
    }
    # A new file every time: while the old emulator shuts down, its watchdog still holds the previous log open.
    $log = Join-Path $env:TEMP ("restart-emulator-{0}-{1:yyyyMMdd-HHmmss-fff}.log" -f $consolePort, (Get-Date))
    Say "starting: emulator $arguments (log: $log)"
    $started = Start-Detached $emulatorExe $arguments $log

    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    while ($watch.Elapsed.TotalSeconds -lt $BootTimeoutSec) {
        if ($started.HasExited) {
            Get-Content $log -ErrorAction SilentlyContinue | Select-Object -Last 15 | ForEach-Object { Say $_ }
            throw "The emulator exited during start (code $($started.ExitCode)). If another instance of '$Avd' is writable, close it first: only read-only instances can share an AVD."
        }
        if ((Invoke-Timed $adb "-s $serial shell getprop sys.boot_completed" 8) -eq '1') {
            $newPid = @(Get-NetTCPConnection -State Listen -LocalPort $consolePort -ErrorAction SilentlyContinue | ForEach-Object { $_.OwningProcess } | Sort-Object -Unique) -join ', '
            Say ("RESTARTED {0} (new PID {1}), booted in {2:N0} s" -f $serial, $newPid, $watch.Elapsed.TotalSeconds)
            return
        }
        Start-Sleep -Seconds 3
    }
    throw "$serial did not finish booting within $BootTimeoutSec s. See $log."
}

# ---------------------------------------------------------------- HarmonyOS
function Get-HarmonyEmulatorExe {
    foreach ($candidate in @($env:HARMONY_EMULATOR_EXE, 'C:\Program Files\Huawei\DevEco Studio\tools\emulator\Emulator.exe')) {
        if ($candidate -and (Test-Path $candidate)) { return $candidate }
    }
    throw 'HarmonyOS Emulator.exe not found. Set HARMONY_EMULATOR_EXE to its full path.'
}

function Restart-Harmony {
    if (-not $Name) { throw 'HarmonyOS needs -Name (see: Emulator.exe -list).' }
    $exe = Get-HarmonyEmulatorExe
    $hdc = Join-Path (Split-Path (Split-Path (Split-Path $exe))) 'sdk\default\openharmony\toolchains\hdc.exe'
    $pattern = '-(hvd|start)\s+("' + [regex]::Escape($Name) + '"|' + [regex]::Escape($Name) + '(\s|$))'
    $running = @(Get-CimInstance Win32_Process | Where-Object {
            $_.ExecutablePath -and $_.ExecutablePath -like '*Huawei*' -and $_.Name -ne 'devecostudio64.exe' -and $_.CommandLine -match $pattern })
    $targets = @($running | ForEach-Object { [int]$_.ProcessId })
    if ($targets.Count) { Say "target: HarmonyOS '$Name', PIDs $($targets -join ', ')" } else { Say "HarmonyOS '$Name' is not running" }
    if ($DryRun) { Say "dry run: would stop PIDs [$($targets -join ', ')]$(if (-not $StopOnly) { " and start '$Name'" })"; return }

    if ($targets.Count) {
        if ($null -eq (Invoke-Timed $exe "-stop ""$Name""" 20)) { Say 'Emulator.exe -stop timed out' }
        $alive = @(Wait-Gone $targets 15)
        if ($alive.Count) {
            Say "still alive: forcing PIDs $($alive -join ', ')"
            foreach ($id in $alive) { Stop-Tree $id }
            $alive = @(Wait-Gone $targets 30)
            if ($alive.Count) { throw "Could not stop PIDs $($alive -join ', '). Run this in an elevated PowerShell." }
        }
        Say "STOPPED HarmonyOS '$Name'"
    }
    if ($StopOnly) { return }

    $deployed = Join-Path $env:LOCALAPPDATA 'Huawei\Emulator\deployed'
    $images = Join-Path $env:LOCALAPPDATA 'Huawei\Sdk'
    $arguments = "-hvd ""$Name"" -path ""$deployed"" -imageRoot ""$images"""
    $log = Join-Path $env:TEMP ("restart-emulator-harmony-{0:yyyyMMdd-HHmmss-fff}.log" -f (Get-Date))
    Say "starting: Emulator.exe $arguments (log: $log)"
    $null = Start-Detached $exe $arguments $log

    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    while ($watch.Elapsed.TotalSeconds -lt $BootTimeoutSec) {
        $list = Invoke-Timed $hdc 'list targets' 10
        if ($list -and $list -notmatch '\[Empty\]') {
            $serial = ($list -split '\r?\n')[0].Trim()
            if ((Invoke-Timed $hdc "-t $serial shell param get bootevent.boot.completed" 10) -eq 'true') {
                Say ("RESTARTED HarmonyOS '{0}' ({1}), booted in {2:N0} s" -f $Name, $serial, $watch.Elapsed.TotalSeconds)
                return
            }
        }
        Start-Sleep -Seconds 3
    }
    throw "HarmonyOS '$Name' did not finish booting within $BootTimeoutSec s. See $log."
}

if ($Platform -eq 'android') { Restart-Android } else { Restart-Harmony }
