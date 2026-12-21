#!/bin/sh
# Prepares the React Native for OpenHarmony example: fetches CYLTabBarController's HarmonyOS library (the tab bar) at
# its pinned commit, copies in what is shared with the iOS/Android example (the library, the Tags and Classify pages,
# the Lottie files, the shared database), runs RNOH's codegen and bundles the JS. Then build harmony/ with hvigor.
# Usage (from harmony-example/): npm install --legacy-peer-deps && sh scripts/setup.sh. Metro needs Node 20+.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
LIB="$HERE/.."
REPO="$LIB/../.."
cd "$HERE"

# CYLTabBarController's HarmonyOS tab bar library, at the commit of this repository's other pins (the copies in
# harmony/ record it in their VENDORED.md files).
CYL_TAB_BAR_COMMIT=b10d47028f4a5e19f3ba60a362534cfe3fa86a4b
CYL_TAB_BAR=CrossPlatform/harmonyos-cyltabbar/cyltabbar
if [ ! -d .deps/CYLTabBarController ]; then
  mkdir -p .deps
  git clone -q --filter=blob:none --no-checkout https://github.com/ChenYilong/CYLTabBarController.git .deps/CYLTabBarController
  git -C .deps/CYLTabBarController sparse-checkout set --no-cone "$CYL_TAB_BAR"
fi
git -C .deps/CYLTabBarController fetch -q origin "$CYL_TAB_BAR_COMMIT" 2>/dev/null || true
# -f: restores the oh-package.json5 that the next step rewrites, so a second run starts from upstream's file.
git -C .deps/CYLTabBarController checkout -q -f "$CYL_TAB_BAR_COMMIT"

# Only the tab bar is fetched. Upstream, it depends on its sibling modules by "file:../<module>"; point those at this
# repository's copies in harmony/ (unmodified, same commit), which classifymenu also uses, so each module is in the
# build once. harmony/build-profile.json5 registers them.
PACKAGE=".deps/CYLTabBarController/$CYL_TAB_BAR/oh-package.json5"
sed -i.cylbak 's#"file:\.\./#"file:../../../../../../../../harmony/#' "$PACKAGE"
rm -f "$PACKAGE.cylbak"
for module in $(sed -n 's#.*"file:\(\.\./[^"]*harmony/[^"]*\)".*#\1#p' "$PACKAGE"); do
  if [ ! -f ".deps/CYLTabBarController/$CYL_TAB_BAR/$module/oh-package.json5" ]; then
    echo "error: cyltabbar needs a module that harmony/ does not have: ${module##*/}" >&2
    exit 1
  fi
done

# The library, as an npm package would install it: its package.json's `harmony.codegenConfig` points codegen-harmony at its spec.
rm -rf node_modules/cyl-collection-view-classify-menu-react-native
mkdir -p node_modules/cyl-collection-view-classify-menu-react-native src
cp -R "$LIB/src" node_modules/cyl-collection-view-classify-menu-react-native/
rm -rf node_modules/cyl-collection-view-classify-menu-react-native/src/__tests__
# Not the library's own package.json (its main and exports point at the built lib/): name, the sources as the entry and the
# `harmony` block (codegen-harmony reads `harmony.codegenConfig`).
node -e 'const p=require(process.argv[1]);require("fs").writeFileSync(process.argv[2],JSON.stringify({name:p.name,version:p.version,main:"src/index.tsx","react-native":"src/index.tsx",harmony:p.harmony}))' "$LIB/package.json" node_modules/cyl-collection-view-classify-menu-react-native/package.json

# The HarmonyOS component of the library (harmony/CylTagListRNView.ets): the app owns the codegen output it imports, so it is
# copied next to it.
cp "$LIB/harmony/CylTagListRNView.ets" harmony/entry/src/main/ets/

# The pages of the iOS/Android example, unchanged.
for f in TagListPage.tsx Slider.tsx i18n.ts dataStrings.ts ClassifyPage.tsx PlacesDatabase.ts launchOptions.ts theme.ts \
  glassStyle.ts; do
  cp "$LIB/example/src/$f" src/
done

# The Lottie files the tags play (rawfiles, as in harmony/entry) and the shared database of the Classify page.
mkdir -p harmony/entry/src/main/resources/rawfile
cp "$REPO"/harmony/entry/src/main/resources/rawfile/tab_*.json harmony/entry/src/main/resources/rawfile/
# The Rive and SVGA files of the shared Tags page ("asset:house.riv", "asset:tab_home.svga"), with their licenses.
cp "$REPO"/harmony/entry/src/main/resources/rawfile/rive/*.riv "$REPO"/harmony/entry/src/main/resources/rawfile/rive/LICENSE-*.txt \
  harmony/entry/src/main/resources/rawfile/
cp "$REPO"/harmony/entry/src/main/resources/rawfile/svga/*.svga harmony/entry/src/main/resources/rawfile/
cp "$REPO"/harmony/entry/src/main/resources/rawfile/svga/NOTICE.md harmony/entry/src/main/resources/rawfile/NOTICE-svga.md
cp "$REPO/Example-Shared/Database/cyl_places.sqlite" harmony/entry/src/main/resources/rawfile/

npx react-native codegen-harmony --no-safety-check \
  --cpp-output-path ./harmony/entry/src/main/cpp/generated --ets-output-path ./harmony/entry/src/main/ets/generated
npx react-native bundle-harmony --dev false

# RNOH 0.86.1 calls a WebSocket API of API 26 behind a run-time check; this cast lets it compile on API 21 SDKs.
if [ -d harmony/oh_modules ]; then
  # `-i.cylbak` works with BSD sed (macOS) and GNU sed (Linux, Git Bash on Windows); `-i ''` is BSD only.
  find harmony/oh_modules/.ohpm -path '*turboModules/WebSocketTurboModule.ts' -exec sed -i.cylbak \
    "s/      ws.on('openInfo', (err: BusinessError, value: webSocket.WebSocketOpenInfo) => {/      (ws as ESObject).on('openInfo', (err: BusinessError, value: ESObject) => {/" {} \;
  find harmony/oh_modules/.ohpm -name '*.cylbak' -delete
fi
