#!/usr/bin/env bash
# Usage: ./release-ram.sh [options]      Guide: docs/Release-RAM.md      macOS only.
#   --dry-run                 print what would happen, change nothing
#   --keep "<udid|port>,..."  iOS simulator UDIDs or Android console ports to keep
#   --close-active            also shut down simulators and emulators that look in use
#   --restart "<args>"        force-restart one afterwards: "ios <udid|name>", "android <port> [avd]", "harmony <name>"
#   --max-ios <n>             restart at most n booted iOS simulators and shut the others down (default 2, 0: all)
#   --skip-apps | --skip-emulators | --skip-ios-restart | --skip-dim
#   --skip-gui                leave out the steps that control the screen or other apps by script: closing Finder
#                             windows, mirroring, dimming, Reduce Transparency and hiding iTerm2 (for agents and SSH)
#
# Closes the apps listed in the guide, restarts Finder, shuts down inactive simulators and emulators, force-restarts the
# remaining iOS simulators (at most --max-ios), mirrors and dims the displays, turns on Reduce Transparency and hides
# iTerm2 (it keeps running). A simulator is ACTIVE when a test or adb client refers to it, or when the shared lock file
# (LOCK_FILE, default /tmp/heavy.lock) exists; active ones and those in --keep are not touched.
set -u
cd "$(dirname "$0")" || exit 1
HELPER="scripts/release-ram/restart-emulator.sh"
MIRROR="scripts/release-ram/display-mirror.swift"
LOCK_FILE=${LOCK_FILE:-/tmp/heavy.lock}

say() { echo "[release-ram] $*"; }

DRY_RUN=0 KEEP="" CLOSE_ACTIVE=0 RESTART="" SKIP_APPS=0 SKIP_EMULATORS=0 SKIP_DIM=0 SKIP_IOS_RESTART=0 SKIP_GUI=0 MAX_IOS=2
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --keep) KEEP=${2:-}; shift ;;
    --close-active) CLOSE_ACTIVE=1 ;;
    --restart) RESTART=${2:-}; shift ;;
    --skip-apps) SKIP_APPS=1 ;;
    --skip-emulators) SKIP_EMULATORS=1 ;;
    --skip-dim) SKIP_DIM=1 ;;
    --skip-ios-restart) SKIP_IOS_RESTART=1 ;;
    --skip-gui) SKIP_GUI=1 ;;
    --max-ios) MAX_IOS=${2:-}; shift ;;
    *) say "unknown option $1"; exit 2 ;;
  esac
  shift
done
case "$MAX_IOS" in ''|*[!0-9]*) say "--max-ios needs a number"; exit 2 ;; esac
[ "$(uname -s)" = Darwin ] || { say "this script is for macOS; on Windows run release-ram.ps1"; exit 1; }

run() { if [ "$DRY_RUN" = 1 ]; then say "dry run: $*"; else "$@"; fi; }

# PIDs of this script and its parents: never closed, even when the script runs in a terminal of a listed app.
OWN_PIDS=" "
pid=$$
while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
  OWN_PIDS="$OWN_PIDS$pid "
  pid=$(ps -o ppid= -p "$pid" | tr -d ' ')
done
own() { case "$OWN_PIDS" in *" $1 "*) return 0 ;; esac; return 1; }

# Main processes of running apps as "pid<TAB>bundle name<TAB>bundle ID". Only <outermost>.app/Contents/MacOS/<executable> counts, so
# tools inside a bundle (xcodebuild, simctl and Simulator inside Xcode.app) are not taken for the app. It reads the
# process list, so it needs no Automation permission.
running_apps() {
  ps -axo pid=,comm= | awk '{
    pid = $1; sub(/^[[:space:]]*[0-9]+[[:space:]]+/, "")
    at = index($0, ".app/"); if (!at) next
    rest = substr($0, at + 5); if (rest !~ /^Contents\/MacOS\/[^\/]+$/) next
    bundle = substr($0, 1, at + 3); name = substr($0, 1, at - 1); sub(/.*\//, "", name)
    print pid "\t" name "\t" bundle
  }' | while IFS=$'\t' read -r pid name bundle; do
    printf '%s\t%s\t%s\n' "$pid" "$name" "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$bundle/Contents/Info.plist" 2>/dev/null)"
  done
}

# end_pids <pid>...: TERM, then KILL what is left after five seconds
end_pids() {
  local pid
  for pid in "$@"; do kill "$pid" 2>/dev/null; done
  sleep 5
  for pid in "$@"; do kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null; done
}

# close_matches <label> <rows "pid<TAB>name">
close_matches() {
  local label=$1 rows=$2 pid pids="" names=""
  while IFS=$'\t' read -r pid name; do
    [ -n "$pid" ] || continue
    if own "$pid"; then say "$label: PID $pid runs this script, left open"; continue; fi
    pids="$pids $pid"; names="$names$name;"
  done <<<"$rows"
  [ -n "$pids" ] || { say "$label: not running"; return; }
  say "$label: closing $names (PID$pids)"
  [ "$DRY_RUN" = 1 ] && return
  # shellcheck disable=SC2086
  end_pids $pids
}

# close_apps <extended regex, lower case> <label>: matched against the app bundle name; a pattern that does not start
# with ^ is matched against the bundle ID too (JetBrains apps and apps with a translated name carry it only there).
close_apps() {
  close_matches "$2" "$(printf '%s\n' "$APPS" | awk -F'\t' -v re="$1" 'tolower($2) ~ re || (substr(re, 1, 1) != "^" && tolower($3) ~ re) { print $1 "\t" $2 }')"
}

# close_commands <label> <name>: command-line tools (no app bundle) whose executable is exactly <name>
close_commands() {
  close_matches "$1" "$(ps -axo pid=,command= | awk -v want="$2" '{ n = split($2, part, "/"); if (part[n] == want) print $1 "\t" want " (command line)" }')"
}

if [ "$SKIP_APPS" = 0 ]; then
  APPS=$(running_apps)
  close_apps '^cleanmymac' 'CleanMyMac'
  close_apps '^(wechatwebdevtools|wechatdevtools|微信开发者工具)$' 'WeChat DevTools (mini programs)'
  close_apps '^deveco' 'DevEco Studio (HarmonyOS IDE)'
  close_apps '^obsidian$' 'Obsidian'
  close_apps '^xcode(-beta)?$' 'Xcode'
  close_apps '^android studio' 'Android Studio'
  close_apps '^google chrome$' 'Google Chrome'
  close_apps 'baidu' 'apps with "baidu"'
  close_apps 'onedrive' 'OneDrive'
  close_apps 'copilot' 'apps with "Copilot"'
  close_apps 'jetbrains' 'JetBrains apps'
  close_apps '^bionic$' 'Bionic'
  close_apps '^opencode' 'OpenCode'
  close_commands 'OpenCode service' opencode
  close_apps '^minimax' 'MiniMax Code'
  close_commands 'MiniMax command line' minimax
  close_apps '^textexpander' 'TextExpander'

  if command -v watchman >/dev/null 2>&1; then run watchman shutdown-server; else say 'watchman: not installed'; fi
  if pgrep -f 'GradleDaemon|KotlinCompileDaemon' >/dev/null; then
    say 'stopping Gradle and Kotlin daemons'
    run pkill -f 'GradleDaemon|KotlinCompileDaemon'
  else
    say 'Gradle: no daemon running'
  fi
  if [ "$SKIP_GUI" = 0 ]; then
    say 'closing all Finder windows'
    run osascript -e 'tell application "Finder" to close every window'
  fi
  say 'restarting Finder (a file copy running in Finder is cancelled)'
  run killall Finder
fi

kept() { case ",$KEEP," in *",$1,"*) return 0 ;; esac; return 1; }

if [ "$SKIP_EMULATORS" = 0 ]; then
  LOCKED=0
  if [ -e "$LOCK_FILE" ]; then say "shared lock $LOCK_FILE is held: $(cat "$LOCK_FILE" 2>/dev/null)"; LOCKED=1; fi

  # Booted iOS simulators: kept and active ones are not touched. Of the others, as many as --max-ios still allows are
  # force-restarted (those a client was using first); the rest are shut down. Nothing is deleted.
  PROTECTED=0 BUSY="" IDLE=""
  for udid in $(xcrun simctl list devices booted 2>/dev/null | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}'); do
    if kept "$udid"; then say "keeping simulator $udid: you asked to keep it"; PROTECTED=$((PROTECTED + 1)); continue; fi
    in_use=0
    pgrep -f "(xcodebuild|simctl (launch|spawn|io)|XCTRunner).*$udid" >/dev/null && in_use=1
    if [ "$CLOSE_ACTIVE" = 0 ]; then
      if [ "$in_use" = 1 ]; then say "keeping simulator $udid: a test or client uses it"; PROTECTED=$((PROTECTED + 1)); continue; fi
      if [ "$LOCKED" = 1 ]; then say "keeping simulator $udid: the shared lock is held"; PROTECTED=$((PROTECTED + 1)); continue; fi
    fi
    if [ "$in_use" = 1 ]; then BUSY="$BUSY $udid"; else IDLE="$IDLE $udid"; fi
  done
  SLOTS=$((MAX_IOS - PROTECTED))
  [ "$SKIP_IOS_RESTART" = 1 ] && SLOTS=0
  [ "$PROTECTED" -gt "$MAX_IOS" ] && say "warning: $PROTECTED simulators are kept or in use, more than --max-ios $MAX_IOS"
  FAILED=0
  for udid in $BUSY $IDLE; do
    if [ "$SLOTS" -gt 0 ]; then
      SLOTS=$((SLOTS - 1))
      say "force-restarting simulator $udid"
      if [ "$DRY_RUN" = 1 ]; then bash "$HELPER" ios "$udid" --dry-run; else bash "$HELPER" ios "$udid" || FAILED=1; fi
    else
      say "shutting down simulator $udid"
      run bash "$HELPER" ios "$udid" --stop-only
    fi
  done

  for port in $(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk '$1 ~ /^qemu/ { n = split($9, a, ":"); p = a[n]; if (p >= 5554 && p <= 5682 && p % 2 == 0) print p }' | sort -u); do
    if kept "$port"; then say "keeping emulator-$port: you asked to keep it"; continue; fi
    if [ "$CLOSE_ACTIVE" = 0 ]; then
      if pgrep -f "adb .*-s emulator-$port( |$)" >/dev/null; then say "keeping emulator-$port: an adb client is attached"; continue; fi
      if [ "$LOCKED" = 1 ]; then say "keeping emulator-$port: the shared lock is held"; continue; fi
    fi
    say "emulator-$port is inactive: shutting it down"
    run bash "$HELPER" android "$port" --stop-only
  done

  pgrep -lf 'Emulator.* -(hvd|start) ' 2>/dev/null | sed -nE 's/.* -(hvd|start) "?([^"-]*[^"[:space:]-])"?.*/\2/p' | sort -u | while read -r name; do
    if [ "$CLOSE_ACTIVE" = 0 ] && [ "$LOCKED" = 1 ]; then say "keeping HarmonyOS '$name': the shared lock is held"; continue; fi
    say "HarmonyOS '$name' is inactive: shutting it down"
    run bash "$HELPER" harmony "$name" --stop-only
  done
fi

if [ -n "$RESTART" ]; then
  # "ios <udid|name>" and "harmony <name>": the name may contain spaces. "android <port> [avd]".
  read -r platform target <<<"$RESTART"
  if [ "$platform" = android ]; then
    read -r port avd <<<"$target"
    set -- android "$port"
    [ -n "$avd" ] && set -- "$@" "$avd"
  else
    set -- "$platform" "$target"
  fi
  [ "$DRY_RUN" = 1 ] && set -- "$@" --dry-run
  bash "$HELPER" "$@" || exit 1
fi

if [ "$SKIP_GUI" = 0 ]; then
  say 'mirroring all displays'
  if [ "$DRY_RUN" = 1 ]; then swift "$MIRROR" --dry-run; else swift "$MIRROR" || say 'mirroring failed: set it in System Settings > Displays'; fi
fi

if [ "$SKIP_GUI" = 0 ] && [ "$SKIP_DIM" = 0 ]; then
  say 'dimming displays to nearly black'
  if command -v brightness >/dev/null 2>&1; then
    run brightness 0.02
  elif [ "$DRY_RUN" = 1 ]; then
    say 'dry run: would press the brightness-down key 16 times, leaving one step on'
  else
    # Brightness-down key (145) to zero, then one step up (144): nearly black, not off. Needs Accessibility permission.
    osascript -e 'tell application "System Events"
      repeat 16 times
        key code 145
      end repeat
      key code 144
    end tell' || say 'allow this terminal under Privacy & Security > Accessibility, or install "brightness" (brew install brightness)'
  fi
  say 'external displays may ignore this; use their own controls (see the guide)'
fi

if [ "$SKIP_GUI" = 0 ]; then
  if [ "$(defaults read com.apple.universalaccess reduceTransparency 2>/dev/null)" = 1 ]; then
    say 'Reduce Transparency: already on'
  elif [ "$DRY_RUN" = 1 ]; then
    say 'dry run: would turn on Reduce Transparency'
  elif defaults write com.apple.universalaccess reduceTransparency -bool true 2>/dev/null &&
    [ "$(defaults read com.apple.universalaccess reduceTransparency 2>/dev/null)" = 1 ]; then
    say 'Reduce Transparency: setting written; log out and in if it does not show'
  else
    say 'turn on Reduce Transparency by hand: System Settings > Accessibility > Display (macOS refused the change)'
  fi
fi

if [ "${FAILED:-0}" = 1 ]; then say 'done, but a simulator did not restart (see above)'; else say 'done'; fi

# Last, so that you can read everything above first: hide every iTerm2 window. iTerm2 and its sessions keep running.
if [ "$SKIP_GUI" = 0 ]; then
  say 'hiding iTerm2 (click its Dock icon to show it again)'
  run osascript -e 'tell application "System Events" to if exists process "iTerm2" then set visible of process "iTerm2" to false' ||
    say 'allow this terminal under System Settings > Privacy & Security > Automation, or press Command-H in iTerm2'
fi
exit "${FAILED:-0}"
