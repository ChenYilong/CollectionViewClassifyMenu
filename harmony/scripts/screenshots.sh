#!/bin/sh
# Screenshots of every demo of the HarmonyOS example on the running emulator (docs/harmony-verification.md rows B,
# E3 and F2): builds and installs the example, opens each screen with the launch options of CYLLaunchOptions
# (cylScreen, cylScreenParam, cylLanguage, cylColorMode), and saves harmonyos-<name>.jpeg into the image repository's
# CollectionViewClassifyMenu/docs/assets (docs/instructions/docs.md "Documentation assets"). CYL_IMAGE_REPO: a clone of
# https://github.com/ChenYilong/ChenYilong (default: ../ChenYilong next to this repository); commit and push it there.
# Usage: harmony/scripts/screenshots.sh [name ...] (default: all). DEVECO: DevEco Studio's folder.
set -eu
if [ -z "${DEVECO:-}" ]; then
  if [ -d "/c/Program Files/Huawei/DevEco Studio" ]; then DEVECO="/c/Program Files/Huawei/DevEco Studio"
  else DEVECO=/Applications/DevEco-Studio.app/Contents; fi
fi
PROJECT=$(cd "$(dirname "$0")/.." && pwd)
OUT="${CYL_IMAGE_REPO:-$PROJECT/../../ChenYilong}/CollectionViewClassifyMenu/docs/assets"
mkdir -p "$OUT"
HDC_BIN="$DEVECO/sdk/default/openharmony/toolchains/hdc"
# HDC_TARGET: the device to use when several run (hdc list targets), e.g. 127.0.0.1:5563.
hdc() { if [ -n "${HDC_TARGET:-}" ]; then "$HDC_BIN" -t "$HDC_TARGET" "$@"; else "$HDC_BIN" "$@"; fi; }
HDC=hdc
BUNDLE=com.cyl.classifymenu.example
WAIT=${WAIT:-3}

if [ -z "${SKIP_INSTALL:-}" ]; then
  sh "$PROJECT/scripts/build.sh" >/dev/null
  # An x86_64 emulator cannot load the arm64-only Rive and PAG libraries (install error 9568347): install the "emulator"
  # target there (as ui-test.sh does); phones and arm64 emulators use "default".
  case "$($HDC shell param get const.product.cpu.abilist | tr -d '')" in
    *arm64-v8a*) TARGET=default ;;
    *) TARGET=emulator ;;
  esac
  $HDC install -r "$PROJECT/entry/build/default/outputs/$TARGET/entry-$TARGET-unsigned.hap"
fi
mkdir -p "$OUT"

# name | route ('' = the root tab bar) | route parameter (JSON, '' for none) | language | color mode
SCREENS='
root||||
product|CYLProductViewController|||
reviews-memory|CYLReviewListViewController|{"selectedFilterIndex":0,"mode":"memory"}||
reviews-network|CYLReviewListViewController|{"selectedFilterIndex":0,"mode":"network"}||
reviews-database|CYLReviewListViewController|{"selectedFilterIndex":0,"mode":"database"}||
search-home|CYLSearchHomeViewController|||
search-category|CYLSearchCategoryViewController|||
search-category-page|CYLSearchCategoryPageViewController|||
search-discover|CYLSearchDiscoverViewController|||
query-scenarios|CYLQueryScenariosViewController|||
menu-linkage|CYLMenuLinkageViewController|||
styles|CYLTagStyleDemoViewController|||
animations|CYLTagAnimationDemoViewController|||
configuration|CYLTagConfigurationDemoViewController|||
tag-cloud|CYLTagCloudDemoViewController|||
tag-cloud-sample|CYLTagCloudSampleViewController|||
tag-cloud-sub|CYLTagCloudSubViewController|||
tag-cloud-list|CYLTagCloudListViewController|||
tag-cloud-recycler|CYLTagCloudRecyclerViewController|||
hot-search|CYLHotSearchViewController|||
image-tag-sample|CYLImageTagSampleViewController|||
image-tag-edit|CYLImageTagEditViewController|||
image-tag-list|CYLImageTagListViewController|||
tag-container|CYLTagContainerSampleViewController|||
en-root|||en|
en-animations|CYLTagAnimationDemoViewController||en|
zh-hant-styles|CYLTagStyleDemoViewController||zh-Hant|
dark-root||||dark
dark-animations|CYLTagAnimationDemoViewController|||dark
'


echo "$SCREENS" | while IFS='|' read -r name route param language mode; do
  [ -z "$name" ] && continue
  if [ "$#" -gt 0 ]; then
    found=0
    for w in "$@"; do [ "$w" = "$name" ] && found=1; done
    [ "$found" -eq 0 ] && continue
  fi
  args=" --ps cylStill ${CYL_STILL:-1}" # still waves, so shots do not differ (CYL_STILL=0: moving)
  [ -n "$route" ] && args="$args --ps cylScreen $route"
  [ -n "$param" ] && args="$args --ps cylScreenParam '$param'"
  [ -n "$language" ] && args="$args --ps cylLanguage $language"
  [ -n "$mode" ] && args="$args --ps cylColorMode $mode"
  $HDC shell "aa force-stop $BUNDLE" >/dev/null
  $HDC shell "aa start -b $BUNDLE -a EntryAbility$args" >/dev/null
  sleep "$WAIT"
  # The first launch after an install is slower (the app was still starting, so the shot showed the launcher): wait
  # until the app's window is in front, up to 10 more seconds.
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    $HDC shell "hidumper -s WindowManagerService -a '-a'" 2>/dev/null | grep -q "$BUNDLE" && break
    sleep 1
  done
  # The animation screen draws its tags (and their icons) late: at WAIT=8 the shot had empty boxes. Wait until the
  # layout has a tag title cell, up to 20 s, then 2 s more for the icons.
  if [ "$route" = "CYLTagAnimationDemoViewController" ]; then
    for _ in $(seq 1 20); do
      $HDC shell "uitest dumpLayout -p /data/local/tmp/cyl-layout.json" >/dev/null 2>&1
      $HDC shell "cat /data/local/tmp/cyl-layout.json" 2>/dev/null | grep -q "CYLTagListItem-0-0" && break
      sleep 1
    done
    sleep 2
  fi
  $HDC shell "snapshot_display -f /data/local/tmp/cyl-shot.jpeg" >/dev/null
  $HDC file recv /data/local/tmp/cyl-shot.jpeg "$OUT/harmonyos-$name.jpeg" >/dev/null
  echo "harmonyos-$name.jpeg"
done
