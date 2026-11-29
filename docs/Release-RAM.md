# Release RAM

How to free memory on a development PC or Mac by hand: close heavy apps, shut down simulators and emulators nobody is
using, and force-restart the one you need, even when it is busy or frozen.

Find your host's chapter and run its script from the repository root. **Run it with the dry-run option first** and read
what it would close. The scripts close apps without further questions: save your work before you start.

| Host | Script you run | Helper it calls |
|:---|:---|:---|
| [Windows](#windows) | [release-ram.ps1](../release-ram.ps1) | [scripts/release-ram/restart-emulator.ps1](../scripts/release-ram/restart-emulator.ps1) |
| [macOS](#macos) | [release-ram.sh](../release-ram.sh) | [scripts/release-ram/restart-emulator.sh](../scripts/release-ram/restart-emulator.sh) |

## Active and inactive emulators

An emulator is **inactive** when no developer or agent session is debugging on it. Only inactive ones are shut down. The
scripts cannot see people, so they treat an emulator as **active**, and keep it, when any of these is true:

- you name it in the keep option;
- an `adb` or `hdc` client (a shell, `logcat`, a test run) is attached to it (on macOS also an `xcodebuild` or
  `simctl` process that uses the simulator);
- the shared test lock file exists and covers its platform (Windows: `C:\w\heavy.lock`, matched by the words
  "Android" or "HarmonyOS" in it; macOS: `/tmp/heavy.lock`, which keeps everything).

A session that is idle between two commands can look inactive. If you are not sure, ask, or use the keep option. When you
**know** nobody is debugging, the close-active option shuts down all of them except the ones you keep.

## Windows

Open PowerShell in the repository root. If script execution is disabled, put
`powershell -NoProfile -ExecutionPolicy Bypass -File` in front of the script path.

```powershell
# 1. See what would happen
.\release-ram.ps1 -DryRun

# 2. Release RAM
.\release-ram.ps1

# 3. Release RAM and force-restart the emulator you are about to use
.\release-ram.ps1 -RestartAndroidPort 5582 -RestartAvd <AVD name>
.\release-ram.ps1 -RestartHarmony "<virtual device name>"
```

What [release-ram.ps1](../release-ram.ps1) does:

1. Closes Obsidian, Android Studio, Google Chrome and Microsoft Edge: it asks each window to close and forces what is
   left after a few seconds. `msedgewebview2.exe` is not Edge; other apps use it, so it stays.
2. Closes all File Explorer windows and restarts Explorer. A file copy running in Explorer is cancelled.
3. Shuts down inactive Android and HarmonyOS emulators.
4. Restarts the emulator you ask for.

| Option | Effect |
|:---|:---|
| `-DryRun` | Print only. |
| `-SkipApps`, `-SkipExplorer`, `-SkipEmulators` | Leave that step out. |
| `-KeepAndroidPort "5554,5556"` | Keep these Android emulators (the number in `emulator-5554`). |
| `-KeepHarmony "<name>"` | Keep these HarmonyOS emulators. |
| `-CloseActiveEmulators` | Also shut down emulators that look active (the keep options still apply). |
| `-LockFile <path>` | Use another shared lock file. |
| `-RestartAndroidPort <port>`, `-RestartAvd <name>`, `-RestartEmulatorArgs "<args>"` | Force-restart that instance; `-RestartAvd` is needed when it is not running. |
| `-RestartHarmony "<name>"` | Force-restart that HarmonyOS emulator. |

### Force-restart one emulator (it is busy, hung or "already running")

```powershell
adb devices                                   # Android: emulator-<port>
.\scripts\release-ram\restart-emulator.ps1 -Platform android -Port <port>
.\scripts\release-ram\restart-emulator.ps1 -Platform android -Port <port> -Avd <AVD name>   # when it is not running

& "C:\Program Files\Huawei\DevEco Studio\tools\emulator\Emulator.exe" -list                # HarmonyOS names
.\scripts\release-ram\restart-emulator.ps1 -Platform harmony -Name "<name>"
```

Add `-StopOnly` to stop it without starting it again, or `-DryRun` to see the target first. This script does **not**
check whether somebody is using the emulator: it is the forced restart. Tell the people or sessions that use it.

How it works on Android: the instance is found by the port it listens on, so a second instance of the same AVD is not
touched. It tries `adb emu kill` with a time limit, force-kills the process tree if it is still alive, ends the
`adb` clients that held it, removes stale AVD lock files (only when no other instance of that AVD runs) and starts it
again with the same arguments. It then waits for Android to finish booting. Two instances of one AVD work only when
**both** are `-read-only`; the script adds the flag to the one it starts, but it cannot add it to the other one.

If the Android SDK is not found, set `ANDROID_HOME`. For HarmonyOS in another place, set `HARMONY_EMULATOR_EXE`.

## macOS

> Written and syntax-checked (`bash -n`) on Windows. **Not yet run on a Mac.**

```bash
bash release-ram.sh --dry-run
bash release-ram.sh
bash release-ram.sh --restart "ios <simulator UDID or name>"
bash release-ram.sh --restart "android <port> <AVD name>"
```

What [release-ram.sh](../release-ram.sh) does:

1. Closes WeChat DevTools (mini programs), Obsidian, Android Studio, Google Chrome, apps whose name or bundle ID contains
   "baidu", "Copilot" or "JetBrains", OneDrive, Bionic, OpenCode, MiniMax Code and TextExpander.
2. Runs `watchman shutdown-server` (React Native), stops the Gradle and Kotlin daemons, and closes all Finder windows.
3. Shuts down inactive iOS simulators, Android emulators and HarmonyOS emulators.
4. Dims the displays to nearly black (not off). With `brew install brightness` it sets the level directly; without it,
   it presses the brightness keys. External displays often ignore both: use the monitor's buttons or its own tool.

| Option | Effect |
|:---|:---|
| `--dry-run` | Print only. |
| `--skip-apps`, `--skip-emulators`, `--skip-dim` | Leave that step out. |
| `--keep "<udid or port>,..."` | Keep these simulators and Android emulators. |
| `--close-active` | Also shut down the ones that look active. |
| `--restart "<ios\|android\|harmony> <target> [avd]"` | Force-restart one afterwards. |

The first run asks for permission: System Settings > Privacy & Security > Automation (System Events, Finder) and, for the
brightness keys, Accessibility.

### Force-restart one simulator or emulator

```bash
bash scripts/release-ram/restart-emulator.sh ios <udid>
bash scripts/release-ram/restart-emulator.sh android <port> <AVD name>
bash scripts/release-ram/restart-emulator.sh harmony "<name>"
```

See [restart-emulator.sh](../scripts/release-ram/restart-emulator.sh) for `--stop-only`, `--dry-run` and the
environment variables. If an iOS simulator still cannot boot, the script restarts CoreSimulatorService, which also shuts
down every other booted simulator.

## Afterwards

Tell the other developers and agent sessions on **both** hosts that the emulators were restarted and that they can resume
debugging. The scripts do not send this message.

## If memory is still low

The scripts close only what is listed above. Check Task Manager or Activity Monitor for other large processes, such as
local language model servers, and close them yourself if you do not need them.
