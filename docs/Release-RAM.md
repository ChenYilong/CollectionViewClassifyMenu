# Release RAM

How to free memory on a development PC or Mac by hand: close heavy apps, shut down simulators and emulators nobody is
using, and force-restart the one you need, even when it is busy or frozen.

Find your host's chapter and run its script from the repository root. **Run it with the dry-run option first** and read
what it would close. The scripts close apps without further questions: save your work before you start.

| Host | Script you run | Helper it calls |
|:---|:---|:---|
| [Windows](#windows) | [release-ram.ps1](../release-ram.ps1) | [scripts/release-ram/restart-emulator.ps1](../scripts/release-ram/restart-emulator.ps1) |
| [macOS](#macos) | [release-ram.sh](../release-ram.sh) | [scripts/release-ram/restart-emulator.sh](../scripts/release-ram/restart-emulator.sh), [scripts/release-ram/display-mirror.swift](../scripts/release-ram/display-mirror.swift) |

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
> Update, 2026-12-01: extended and run on a Mac (macOS 27.3, Apple silicon, system bash 3.2). What ran and what did not
> is in [Checked on a Mac](#checked-on-a-mac).

### Quick start

Open Terminal (or iTerm2) in the repository root.

```bash
bash release-ram.sh --dry-run      # 1. read what would happen; nothing changes
bash release-ram.sh                # 2. do it; iTerm2 is hidden at the very end
```

Run it yourself from a terminal window. The steps that control other apps or the screen need your permissions and do
not work from a sandboxed shell, such as a coding agent's: there, use `bash release-ram.sh --skip-gui`.

Other forms:

```bash
bash release-ram.sh --keep "<udid>"                            # leave this simulator alone
bash release-ram.sh --close-active                             # only when you know nobody is debugging
bash release-ram.sh --restart "ios <udid or exact name>"       # also force-restart this one
bash release-ram.sh --restart "android <port> <AVD name>"
```

What [release-ram.sh](../release-ram.sh) does, in this order:

1. Closes CleanMyMac, WeChat DevTools (mini programs; the WeChat chat app stays open), DevEco Studio (the HarmonyOS
   IDE), Obsidian, Xcode, Android Studio, Google Chrome, apps whose name or bundle ID contains "baidu", "Copilot" or "JetBrains",
   OneDrive, Bionic, OpenCode (the app and the `opencode` command-line service), MiniMax Code and TextExpander. Only an
   app's main process is matched, so closing Xcode does not end another session's `xcodebuild` or `simctl`.
2. Runs `watchman shutdown-server` (React Native), stops the Gradle and Kotlin daemons, closes all Finder windows and
   restarts Finder.
3. iOS simulators: kept and active ones are not touched. Of the other booted ones, as many as `--max-ios` allows
   (default 2, counting the untouched ones) are force-restarted and the rest are shut down. Nothing is deleted. If more
   than that are in use, it warns and leaves them running.
4. Shuts down inactive Android and HarmonyOS emulators, and force-restarts the one named with `--restart`.
5. Mirrors all displays onto the main one ([display-mirror.swift](../scripts/release-ram/display-mirror.swift)).
6. Dims the displays to nearly black (not off). With `brew install brightness` it sets the level directly; without it,
   it presses the brightness keys. External displays often ignore both: use the monitor's buttons or its own tool.
7. Turns on Reduce Transparency.
8. Hides every iTerm2 window. iTerm2 and the sessions in it keep running; click its Dock icon to bring it back.

| Option | Effect |
|:---|:---|
| `--dry-run` | Print only. |
| `--keep "<udid or port>,..."` | Do not touch these simulators and Android emulators. |
| `--close-active` | Also restart or shut down the ones that look active. |
| `--restart "<ios\|android\|harmony> <target> [avd]"` | Force-restart one too. A name may contain spaces. |
| `--max-ios <n>` | At most this many restarted iOS simulators (default 2; 0 shuts down all inactive ones). |
| `--skip-apps` | Leave out steps 1 and 2. |
| `--skip-emulators` | Leave out steps 3 and 4 (not `--restart`). |
| `--skip-ios-restart` | Shut inactive iOS simulators down instead of restarting them. |
| `--skip-dim` | Leave out step 6. |
| `--skip-gui` | Leave out steps 5 to 8 and closing the Finder windows (Finder is still restarted). |

The first run asks for permission: System Settings > Privacy & Security > Automation (System Events, Finder) and, for the
brightness keys, Accessibility. Closing the apps needs neither.

Mirroring by itself:

```bash
swift scripts/release-ram/display-mirror.swift --status    # list the displays
swift scripts/release-ram/display-mirror.swift             # mirror all onto the main one
swift scripts/release-ram/display-mirror.swift --off       # separate them again
```

The mirroring lasts until you log out or change it in System Settings > Displays.

### Force-restart one simulator or emulator

```bash
bash scripts/release-ram/restart-emulator.sh ios <udid or exact device name>
bash scripts/release-ram/restart-emulator.sh android <port> <AVD name>
bash scripts/release-ram/restart-emulator.sh harmony "<name>"
```

See [restart-emulator.sh](../scripts/release-ram/restart-emulator.sh) for `--stop-only`, `--dry-run` and the
environment variables. It does not check whether somebody uses the device: it ends the `simctl` and `xcodebuild`
processes that name that simulator's UDID (their tests fail), then restarts it. A name must match exactly one device;
otherwise nothing happens and the script prints the UDIDs. A client started without the UDID in its arguments (for
example by device name) is not found; it loses the device when it shuts down. If an iOS simulator still cannot boot, the
script restarts CoreSimulatorService, which also shuts down every other booted simulator.

### Checked on a Mac

2026-12-01, macOS 27.3, Xcode 27.2, system `/bin/bash` 3.2.57, one test simulator on iOS 27.2:

| What | Result |
|:---|:---|
| Busy simulator (an app open, `simctl io ... recordVideo` running) | Restarted in 26 s: the recorder was ended, a new `launchd_sim`, apps launch again |
| Busy and frozen (`kill -STOP` on its `launchd_sim`; it answered nothing for 8 s) | Restarted in 64 s: `simctl shutdown` failed, the script killed that device's `launchd_sim` and booted it again |
| A running `xcodebuild` UI test and `simctl spawn ... log stream` | Restarted in 50 s: both were ended, the simulator boots and answers |
| Dry run while busy | Without `--close-active` the simulator is reported as kept; with it, a restart is planned |
| Device names | An ambiguous name is refused with both UDIDs; an exact name with spaces works, also through `--restart` |
| `release-ram.sh --skip-gui --keep <udid>` | Closed Obsidian, Chrome, Bionic, the `opencode` service and TextExpander, stopped watchman, restarted Finder; none had come back a few minutes later. Another session's UI test on the kept simulator kept running. Free memory 12.5 GB to 19.2 GB |
| Mirroring two displays | Done with `display-mirror.swift` (outside the sandbox) |
| Reduce Transparency | It was already on, so turning it on was **not** exercised |
| Closing Finder windows, dimming, hiding iTerm2 | **Not run.** The sandbox of the agent that tested blocks these Apple Events; they were only dry-run |
| CleanMyMac, Xcode, Android Studio, WeChat DevTools, DevEco Studio, MiniMax Code | Not running, so closing them was **not** exercised |
| Android and HarmonyOS emulators, restart with at most two iOS simulators | **Not run** (no such emulator was running; the only other booted simulator was in use) |

## Afterwards

Tell the other developers and agent sessions on **both** hosts that the emulators were restarted and that they can resume
debugging. The scripts do not send this message.

## If memory is still low

The scripts close only what is listed above. Check Task Manager or Activity Monitor for other large processes, such as
local language model servers, and close them yourself if you do not need them.

## The task behind the macOS chapter

Recorded 2026-12-01, translated from the owner's instruction. The verbatim prompt is in
[issue-progress.md](issue-progress.md).

"I am sure no simulator is being debugged. Close the processes below. When done, tell every Windows and macOS session:
the simulators were restarted; if you were waiting for a simulator to debug on, you can start again.

- Both hosts: close WeChat mini program tools and the HarmonyOS emulators; stop React Native watchman and Gradle; close
  Obsidian, Android Studio, the Android emulators, Chrome and all Finder windows. Shut down or suspend inactive
  simulators; inactive means no session is debugging on it. Close Bionic, opencode, MiniMax Code and TextExpander. Dim
  every display to nearly black.
- macOS (this chapter): close CleanMyMac, WeChat mini program tools, the HarmonyOS IDE and emulators, Gradle, Obsidian,
  Xcode, Android Studio, the Android emulators and Chrome; restart Finder and close all its windows; shut down or
  suspend inactive simulators; restart the iOS simulators and keep at most two; mirror all displays; turn on Reduce
  Transparency; hide every iTerm2 window and keep iTerm2 running in the background."

TODO (Windows): compare [release-ram.ps1](../release-ram.ps1) with the "both hosts" list. The Windows chapter above does
not list watchman, Gradle, WeChat DevTools, Bionic, OpenCode, MiniMax Code, TextExpander or dimming; the script was not
checked here.
