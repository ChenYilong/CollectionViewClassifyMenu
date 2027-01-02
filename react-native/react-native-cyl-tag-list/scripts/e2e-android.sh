#!/bin/sh
# End-to-end check of the example on an Android emulator or device, driven through uiautomator (elements found by
# their text or accessibility label, never by coordinates):
#   scripts/e2e-android.sh [serial] [apk]
# Tags tab: 2x speed, a tag tap reaches JavaScript. Classify tab: every place, Sichuan (川菜), the filter sheet with
# Guangzhou (广州), OK, and the conditions restored after a force-stop (1 place, the same as iOS and Flutter).
# Screenshots go to build/e2e-android/.
set -eu
SERIAL="${1:-emulator-5560}"
APK="${2:-example/android/app/build/outputs/apk/release/app-release.apk}"
PACKAGE=cyltaglist.example
OUT="build/e2e-android"
mkdir -p "$OUT"
adb_() { adb -s "$SERIAL" "$@"; }

# Every pattern lists the English, Simplified and Traditional Chinese words of example/src/i18n.ts and dataStrings.ts,
# so the script runs in any of the example's languages without changing a device setting (any other language shows
# the English words).
SPEED='(Speed|速度)'
HOME_TAG='(Home|首页|首頁)'
SELECTED='(Selected|已选|已選)'
CLASSIFY='(Classify|分类|分類)'
ALL='(All|全部)'
SICHUAN='(Sichuan|川菜)'
GUANGZHOU='(Guangzhou|广州|廣州)'
FILTER='(Filter|筛选|篩選)'
CONFIRM='(OK|确定|確定)'
RESET='(Reset|重置筛选条件|重設篩選條件)'

dump() {
  adb_ shell uiautomator dump /sdcard/cyl-e2e.xml >/dev/null
  adb_ shell cat /sdcard/cyl-e2e.xml
}

# The center of the first node whose text or content-desc matches the extended regular expression $1.
center() {
  bounds=$(dump | tr '>' '\n' | grep -E "(text|content-desc)=\"$1\"" | head -1 | sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/')
  [ -n "$bounds" ] || { echo "FAIL: no element matches /$1/" >&2; exit 1; }
  echo "$bounds" | awk '{ printf "%d %d", ($1 + $3) / 2, ($2 + $4) / 2 }'
}

tap() {
  # shellcheck disable=SC2046
  adb_ shell input tap $(center "$1")
  sleep "${2:-2}"
}

expect_text() {
  if dump | grep -qE "text=\"$1\""; then
    echo "ok: $2"
  else
    echo "FAIL: $2 (no text /$1/)" >&2
    exit 1
  fi
}

shot() { adb_ exec-out screencap -p > "$OUT/$1.png"; }

launch() {
  adb_ shell am start -n "$PACKAGE/.MainActivity" >/dev/null
  sleep 8
}

[ ! -f "$APK" ] || adb_ install -r "$APK" >/dev/null
# The page's waves never let uiautomator find the screen idle: turn the system's animations off (reduce motion, under
# which the example holds the waves still) and put the device's own values back at the end.
SCALES="window_animation_scale transition_animation_scale animator_duration_scale"
RESTORE=""
for scale in $SCALES; do
  value=$(adb_ shell settings get global "$scale" | tr -d '\r')
  if [ "$value" = null ]; then value=1; fi
  RESTORE="$RESTORE $scale=$value"
  adb_ shell settings put global "$scale" 0
done
restore_scales() {
  for pair in $RESTORE; do adb_ shell settings put global "${pair%=*}" "${pair#*=}"; done
}
trap restore_scales EXIT
adb_ shell pm clear "$PACKAGE" >/dev/null
launch

tap '2x' 1
expect_text "$SPEED 2\\.00x" 'the 2x step sets the speed'
tap "$HOME_TAG( .*)?" 2
expect_text "$SELECTED: $HOME_TAG" 'a tag tap reaches JavaScript'
shot tags

tap "$CLASSIFY" 3
expect_text "$ALL · $ALL · $ALL · 83" 'every place at first'
tap "${SICHUAN}[^\"]*" 2
expect_text "${SICHUAN}[^\"]* · $ALL · $ALL · 3" 'the Sichuan tag selects its places'
tap "$FILTER" 3
tap "$GUANGZHOU" 1
shot filter-sheet
tap "$CONFIRM" 3
expect_text "${SICHUAN}[^\"]* · $GUANGZHOU · $ALL · 1" 'the filter ANDs Guangzhou with the tag'
shot classify-filter

adb_ shell am force-stop "$PACKAGE"
launch
tap "$CLASSIFY" 3
expect_text "${SICHUAN}[^\"]* · $GUANGZHOU · $ALL · 1" 'the conditions are restored from the database'
tap "$RESET" 3
expect_text "$ALL · $ALL · $ALL · 83" 'reset brings every place back'
echo "PASS ($OUT)"
