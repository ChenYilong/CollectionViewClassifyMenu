#!/usr/bin/env bash
# Usage:
#   restart-emulator.sh ios <udid|device name> [--stop-only] [--dry-run]
#   restart-emulator.sh android <console port> [avd] [--stop-only] [--dry-run]
#   restart-emulator.sh harmony <virtual device name> [--stop-only] [--dry-run]
#
# Force-restarts (or stops) ONE simulator or emulator on macOS, even while it is busy or frozen. Only the instance you
# name is touched. Android extra arguments: EMULATOR_ARGS="-read-only -no-snapshot" restart-emulator.sh android 5582 AVD
set -u

say() { echo "[restart-emulator] $*"; }
die() { say "$*"; exit 1; }

STOP_ONLY=0
DRY_RUN=0
ARGS=()
for argument in "$@"; do
  case "$argument" in
    --stop-only) STOP_ONLY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    *) ARGS+=("$argument") ;;
  esac
done
[ "${#ARGS[@]}" -ge 2 ] || die "usage: $0 ios|android|harmony <target> [avd] [--stop-only] [--dry-run]"
PLATFORM=${ARGS[0]}
TARGET=${ARGS[1]}
BOOT_TIMEOUT=${BOOT_TIMEOUT:-420}

# Runs a command with a time limit (macOS has no timeout(1) by default), so a frozen device cannot hang the script.
timed() {
  local seconds=$1; shift
  "$@" &
  local pid=$!
  ( sleep "$seconds"; kill -9 "$pid" 2>/dev/null ) >/dev/null 2>&1 &
  local watchdog=$!
  wait "$pid" 2>/dev/null
  local status=$?
  kill "$watchdog" 2>/dev/null
  wait "$watchdog" 2>/dev/null
  return $status
}

force_stop() { # force_stop <pid>...: TERM, then KILL what is left
  local pid
  for pid in "$@"; do kill "$pid" 2>/dev/null; done
  sleep 5
  for pid in "$@"; do kill -0 "$pid" 2>/dev/null && { say "forcing PID $pid"; kill -9 "$pid" 2>/dev/null; }; done
}

# PIDs of the host tools that hold a simulator: simctl and xcodebuild processes whose arguments name its UDID. Matched
# by executable name, so a shell whose command text merely contains the UDID is not taken.
ios_clients() {
  ps -axo pid=,command= | awk -v id="$1" -v self="$$" '$1 != self && index($0, id) {
    n = split($2, part, "/"); if (part[n] == "simctl" || part[n] == "xcodebuild") print $1 }'
}

# Ends them before the restart (like the adb clients on Android). INT first, so a screen recording is finished.
end_ios_clients() {
  local pids pid
  pids=$(ios_clients "$1")
  [ -n "$pids" ] || return 0
  say "ending the clients that hold $1: PID ${pids//$'\n'/ }"
  for pid in $pids; do kill -INT "$pid" 2>/dev/null; done
  sleep 3
  pids=$(ios_clients "$1")
  # shellcheck disable=SC2086
  if [ -n "$pids" ]; then force_stop $pids; fi
  return 0
}

restart_ios() {
  local udid
  # A UDID, or the exact name of one device: a partial name could restart somebody else's simulator.
  udid=$(xcrun simctl list devices available | awk -v want="$TARGET" '
    match($0, /\([0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+\) \([A-Za-z ]+\)[[:space:]]*$/) {
      id = substr($0, RSTART + 1, 36); name = substr($0, 1, RSTART - 2); sub(/^[[:space:]]+/, "", name)
      if (id == want || name == want) print id
    }')
  [ -n "$udid" ] || die "no simulator has the UDID or exact name '$TARGET' (xcrun simctl list devices)"
  [ "$(printf '%s\n' "$udid" | wc -l | tr -d ' ')" = 1 ] || die "several simulators are named '$TARGET'; give the UDID: ${udid//$'\n'/ }"
  local now
  now=$(ios_clients "$udid" | tr '\n' ' ')
  [ "$DRY_RUN" = 1 ] && { say "dry run: would end the clients of $udid, shut it down$([ "$STOP_ONLY" = 1 ] || echo ' and boot it again'); clients now: [$now]"; return 0; }
  end_ios_clients "$udid"
  if ! timed 30 xcrun simctl shutdown "$udid" >/dev/null 2>&1; then say "simctl shutdown did not succeed (already off, or frozen)"; fi
  # A frozen simulator keeps its launchd_sim process: kill only the one of this device.
  local pids
  pids=$(pgrep -f "launchd_sim.*$udid" || true)
  [ -n "$pids" ] && force_stop $pids
  say "STOPPED $udid"
  [ "$STOP_ONLY" = 1 ] && return 0
  if ! timed 60 xcrun simctl boot "$udid"; then
    say "boot failed: restarting CoreSimulatorService (this also shuts down other booted simulators)"
    killall -9 com.apple.CoreSimulator.CoreSimulatorService 2>/dev/null
    sleep 5
    timed 120 xcrun simctl boot "$udid" || die "could not boot $udid"
  fi
  timed "$BOOT_TIMEOUT" xcrun simctl bootstatus "$udid" -b >/dev/null || die "$udid did not finish booting"
  say "RESTARTED $udid"
}

restart_android() {
  local port=$TARGET avd=${ARGS[2]:-}
  case "$port" in ''|*[!0-9]*) die "android needs the console port, e.g. 5554" ;; esac
  local sdk=${ANDROID_HOME:-$HOME/Library/Android/sdk}
  local adb="$sdk/platform-tools/adb" emulator="$sdk/emulator/emulator" serial="emulator-$port"
  [ -x "$emulator" ] || die "no emulator in $sdk (set ANDROID_HOME)"
  local pids command previous=""
  pids=$( { lsof -nP -t -iTCP:"$port" -sTCP:LISTEN; pgrep -f "(qemu-system|emulator).* -port $port( |$)"; } 2>/dev/null | sort -u )
  for pid in $pids; do
    command=$(ps -o command= -p "$pid")
    case "$command" in
      *qemu-system*|*emulator*) ;;
      *) die "port $port is held by a process that is not an emulator (PID $pid). Nothing was stopped." ;;
    esac
    case "$command" in *" -avd "*) previous="-avd ${command#* -avd }" ;; esac
  done
  if [ -z "$avd" ] && [ -n "$previous" ]; then avd=$(echo "$previous" | awk '{print $2}'); fi
  [ "$DRY_RUN" = 1 ] && { say "dry run: would stop PIDs [$(echo $pids)]$([ "$STOP_ONLY" = 1 ] || echo " and start $avd on port $port")"; return 0; }
  if [ -n "$pids" ]; then
    timed 10 "$adb" -s "$serial" emu kill >/dev/null 2>&1 || say "adb emu kill failed or timed out"
    sleep 10
    local alive=""
    for pid in $pids; do kill -0 "$pid" 2>/dev/null && alive="$alive $pid"; done
    [ -n "$alive" ] && force_stop $alive
    say "emulator processes stopped"
  fi
  # adb clients that were holding this serial (the adb server stays).
  pkill -f "adb -s $serial( |$)" 2>/dev/null && say "ended adb clients that held $serial"
  if [ -n "$avd" ] && ! pgrep -f "qemu-system.* -avd $avd( |$)" >/dev/null; then
    local directory="${ANDROID_AVD_HOME:-$HOME/.android/avd}/$avd.avd"
    [ -d "$directory" ] && find "$directory" -maxdepth 1 -name '*.lock' -exec rm -rf {} +
  fi
  [ "$STOP_ONLY" = 1 ] && { say "STOPPED $serial"; return 0; }
  [ -n "$avd" ] || die "not running: give the AVD name to start it"
  local start
  if [ -n "${EMULATOR_ARGS:-}" ]; then start="-avd $avd $EMULATOR_ARGS"
  elif [ -n "$previous" ]; then start=$(echo "$previous" | sed -E 's/ -ports? [^ ]+//')
  else start="-avd $avd -no-snapshot-load"; fi
  if pgrep -f "qemu-system.* -avd $avd( |$)" >/dev/null; then
    case "$start " in *" -read-only "*) ;; *) start="$start -read-only" ;; esac
  fi
  local log="${TMPDIR:-/tmp}/restart-emulator-$port.log"
  say "starting: emulator $start -port $port (log: $log)"
  nohup "$emulator" $start -port "$port" >"$log" 2>&1 &
  local waited=0
  while [ "$waited" -lt "$BOOT_TIMEOUT" ]; do
    [ "$(timed 8 "$adb" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && { say "RESTARTED $serial"; return 0; }
    sleep 3; waited=$((waited + 3))
  done
  die "$serial did not finish booting; see $log"
}

restart_harmony() {
  local app=${DEVECO_HOME:-/Applications/DevEco-Studio.app/Contents}
  local emulator="$app/tools/emulator/Emulator" hdc="$app/sdk/default/openharmony/toolchains/hdc"
  [ -x "$emulator" ] || die "no HarmonyOS emulator at $emulator (set DEVECO_HOME)"
  local pids
  pids=$(pgrep -f "Emulator.* -(hvd|start) \"?$TARGET\"?( |$)" || true)
  [ "$DRY_RUN" = 1 ] && { say "dry run: would stop PIDs [$(echo $pids)]$([ "$STOP_ONLY" = 1 ] || echo " and start '$TARGET'")"; return 0; }
  if [ -n "$pids" ]; then
    timed 20 "$emulator" -stop "$TARGET" >/dev/null 2>&1 || say "Emulator -stop failed or timed out"
    sleep 10
    local alive=""
    for pid in $pids; do kill -0 "$pid" 2>/dev/null && alive="$alive $pid"; done
    [ -n "$alive" ] && force_stop $alive
    say "STOPPED HarmonyOS '$TARGET'"
  fi
  [ "$STOP_ONLY" = 1 ] && return 0
  local log="${TMPDIR:-/tmp}/restart-emulator-harmony.log"
  nohup "$emulator" -hvd "$TARGET" -path "${HARMONY_HVD_PATH:-$HOME/.Huawei/Emulator/deployed}" -imageRoot "${HARMONY_IMAGE_ROOT:-$HOME/Library/Huawei/Sdk}" >"$log" 2>&1 &
  local waited=0
  while [ "$waited" -lt "$BOOT_TIMEOUT" ]; do
    [ "$(timed 10 "$hdc" shell param get bootevent.boot.completed 2>/dev/null | tr -d '\r')" = true ] && { say "RESTARTED HarmonyOS '$TARGET'"; return 0; }
    sleep 3; waited=$((waited + 3))
  done
  die "'$TARGET' did not finish booting; see $log"
}

case "$PLATFORM" in
  ios) restart_ios ;;
  android) restart_android ;;
  harmony) restart_harmony ;;
  *) die "unknown platform '$PLATFORM'" ;;
esac
