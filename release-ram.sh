#!/usr/bin/env bash
# Usage: ./release-ram.sh [options]      Guide: docs/Release-RAM.md      macOS only.
#   --dry-run                 print what would happen, change nothing
#   --keep "<udid|port>,..."  iOS simulator UDIDs or Android console ports to keep
#   --close-active            also shut down simulators and emulators that look in use
#   --restart "<args>"        force-restart one afterwards: "ios <udid|name>", "android <port> [avd]", "harmony <name>"
#   --skip-apps | --skip-emulators | --skip-dim
#
# Closes the apps listed in the guide, closes all Finder windows, shuts down inactive simulators and emulators and dims
# the displays. A simulator is ACTIVE (kept) when it is in --keep, when a test or adb client refers to it, or when the
# shared lock file (LOCK_FILE, default /tmp/heavy.lock) exists.
set -u
cd "$(dirname "$0")" || exit 1
HELPER="scripts/release-ram/restart-emulator.sh"
LOCK_FILE=${LOCK_FILE:-/tmp/heavy.lock}

say() { echo "[release-ram] $*"; }

DRY_RUN=0 KEEP="" CLOSE_ACTIVE=0 RESTART="" SKIP_APPS=0 SKIP_EMULATORS=0 SKIP_DIM=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --keep) KEEP=${2:-}; shift ;;
    --close-active) CLOSE_ACTIVE=1 ;;
    --restart) RESTART=${2:-}; shift ;;
    --skip-apps) SKIP_APPS=1 ;;
    --skip-emulators) SKIP_EMULATORS=1 ;;
    --skip-dim) SKIP_DIM=1 ;;
    *) say "unknown option $1"; exit 2 ;;
  esac
  shift
done
[ "$(uname -s)" = Darwin ] || { say "this script is for macOS; on Windows run release-ram.ps1"; exit 1; }

run() { if [ "$DRY_RUN" = 1 ]; then say "dry run: $*"; else "$@"; fi; }

# Running apps as "pid<TAB>name<TAB>bundle id", from System Events (apps, not command lines, so an editor that merely
# has a "copilot" extension is not matched).
running_apps() {
  osascript <<'APPLESCRIPT' 2>/dev/null
set rows to ""
tell application "System Events"
  repeat with p in application processes
    set b to bundle identifier of p
    if b is missing value then set b to ""
    set rows to rows & (unix id of p) & tab & (name of p) & tab & b & linefeed
  end repeat
end tell
return rows
APPLESCRIPT
}

# close_apps <extended regex matched against "name<TAB>bundle id", case-insensitive> <label>
close_apps() {
  local pattern=$1 label=$2 rows pid
  rows=$(printf '%s\n' "$APPS" | awk -F'\t' 'NF >= 2 { print $1 "\t" $2 " " $3 }' | grep -iE "$(printf '\t').*($pattern)" || true)
  [ -n "$rows" ] || { say "$label: not running"; return; }
  say "$label: closing $(echo "$rows" | cut -f2 | tr '\n' ';')"
  [ "$DRY_RUN" = 1 ] && return
  for pid in $(echo "$rows" | cut -f1); do kill "$pid" 2>/dev/null; done
  sleep 5
  for pid in $(echo "$rows" | cut -f1); do kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null; done
}

if [ "$SKIP_APPS" = 0 ]; then
  APPS=$(running_apps)
  [ -n "$APPS" ] || say "could not list apps: allow this terminal under System Settings > Privacy & Security > Automation"
  close_apps 'wechatwebdevtools|wechatdevtools|微信开发者工具|com\.tencent\.webplusdevtools' 'WeChat DevTools (mini programs)'
  close_apps 'obsidian' 'Obsidian'
  close_apps 'android studio|com\.google\.android\.studio' 'Android Studio'
  close_apps 'google chrome|com\.google\.chrome' 'Google Chrome'
  close_apps 'baidu' 'apps with "baidu"'
  close_apps 'onedrive' 'OneDrive'
  close_apps 'copilot' 'apps with "Copilot"'
  close_apps 'jetbrains' 'JetBrains apps'
  close_apps 'bionic' 'Bionic'
  close_apps 'opencode' 'OpenCode'
  close_apps 'minimax' 'MiniMax Code'
  close_apps 'textexpander' 'TextExpander'

  if command -v watchman >/dev/null 2>&1; then run watchman shutdown-server; else say 'watchman: not installed'; fi
  if pgrep -f 'GradleDaemon|KotlinCompileDaemon' >/dev/null; then
    say 'stopping Gradle and Kotlin daemons'
    run pkill -f 'GradleDaemon|KotlinCompileDaemon'
  else
    say 'Gradle: no daemon running'
  fi
  say 'closing all Finder windows'
  run osascript -e 'tell application "Finder" to close every window'
fi

kept() { case ",$KEEP," in *",$1,"*) return 0 ;; esac; return 1; }

if [ "$SKIP_EMULATORS" = 0 ]; then
  LOCKED=0
  if [ -e "$LOCK_FILE" ]; then say "shared lock $LOCK_FILE is held: $(cat "$LOCK_FILE" 2>/dev/null)"; LOCKED=1; fi

  for udid in $(xcrun simctl list devices booted 2>/dev/null | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}'); do
    if kept "$udid"; then say "keeping simulator $udid: you asked to keep it"; continue; fi
    if [ "$CLOSE_ACTIVE" = 0 ]; then
      if pgrep -f "(xcodebuild|simctl (launch|spawn|io)|XCTRunner).*$udid" >/dev/null; then say "keeping simulator $udid: a test or client uses it"; continue; fi
      if [ "$LOCKED" = 1 ]; then say "keeping simulator $udid: the shared lock is held"; continue; fi
    fi
    say "simulator $udid is inactive: shutting it down"
    run bash "$HELPER" ios "$udid" --stop-only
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

if [ "$SKIP_DIM" = 0 ]; then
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

if [ -n "$RESTART" ]; then
  # shellcheck disable=SC2086
  if [ "$DRY_RUN" = 1 ]; then bash "$HELPER" $RESTART --dry-run; else bash "$HELPER" $RESTART; fi || exit 1
fi
say 'done'
