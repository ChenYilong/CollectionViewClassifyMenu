#!/bin/bash
# Publishes the platform packages of one release tag (iOS is the SwiftPM tag and its mirror: scripts/release.sh).
#
#   scripts/publish-platforms.sh <platform> <x.y.z> [--publish]
#   platform: android | react-native | mini-program | flutter | all | harmonyos (prints the manual steps)
#
# Without --publish nothing is uploaded: the package is built in a temporary copy and checked (a dry run). With --publish the
# upload runs, and a missing credential stops with the name of the secret, like the SwiftPM mirror step (SWIFT_MIRROR_TOKEN).
# Versions on these registries can never be replaced, so every platform first asks its registry whether the version is already
# there and then does nothing (a repair run of one platform is safe). Modelled on CYLDeallocBlockExecutor's script of the same
# name; secrets and setup: docs/Publishing-Platforms.md.
#   android       MAVEN_CENTRAL_USERNAME, MAVEN_CENTRAL_PASSWORD (Central Portal user token), SIGNING_KEY, SIGNING_PASSWORD
#   npm           none with a trusted publisher (GitHub OIDC); NPM_TOKEN until the package exists (first publish) or as a fallback
#   flutter       none (pub.dev OIDC; the first version is published by hand)
# Android, React Native and Flutter need io.github.chenyilong:cyl-animated-item on Maven Central (CYLTabBarController
# publishes it): without it their Android part cannot resolve, so they stop before any upload. The tracked directories are never
# edited: each package is staged in a temporary copy, version from the tag. Nothing here tags, merges or changes a registry setting.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
PLATFORM="${1:-}"; VERSION="${2:-}"; MODE="${3:-dry-run}"
REPO_URL="https://github.com/ChenYilong/CollectionViewClassifyMenu"
MAVEN_GROUP="io.github.chenyilong"
MAVEN_PATH="$(printf '%s' "$MAVEN_GROUP" | tr . /)"   # io/github/chenyilong (bash 3.2 keeps the backslash of ${x//./\/})
TABBAR_ARTIFACT="cyl-animated-item"
TABBAR_VERSION="$(sed -n 's/.*"io\.github\.chenyilong:cyl-animated-item:\([0-9.]*\)".*/\1/p' android/merged/library/build.gradle.kts)"
NPM_RN="cyl-collection-view-classify-menu-react-native"
NPM_MP="cyl-collection-view-classify-menu-miniprogram"
PUB_NAME="cyl_collection_view_classify_menu"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-publish.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

usage() { sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
[[ -n "$PLATFORM" ]] || usage
[[ "$PLATFORM" = harmonyos ]] || printf '%s' "$VERSION" | grep -E -q '^[0-9]+\.[0-9]+\.[0-9]+$' || usage
case "$MODE" in dry-run|--publish) ;; *) usage ;; esac
PUBLISH=false; [[ "$MODE" = "--publish" ]] && PUBLISH=true

# The tag is the release: the version files must say it and, for an upload, both repositories must have it (Release workflow gate).
if [[ "$PLATFORM" != harmonyos ]]; then
  bash scripts/release-version.sh check "$VERSION"
  if $PUBLISH; then
    # An upload never goes below CYLTabBarController's version (docs/instructions/ci-cd.md); a dry run stays free of the network check.
    bash scripts/check-version-floor.sh "$VERSION"
    sh scripts/check-release-tags.sh "$VERSION"
  fi
fi

need_secret() { # name, how to run by hand
  local secret_name="$1" hint="$2"
  if [[ -z "${!secret_name:-}" ]]; then
    echo "error: the repository secret $secret_name is not set. $hint" >&2
    exit 1
  fi
}

# The Android parts depend on the tab bar's animated item module; on Maven Central only after CYLTabBarController publishes it.
need_tabbar_on_central() { # platform
  local path="$MAVEN_PATH/$TABBAR_ARTIFACT/$TABBAR_VERSION/$TABBAR_ARTIFACT-$TABBAR_VERSION.pom"
  local code; code="$(curl -s -o /dev/null -w '%{http_code}' -I "https://repo1.maven.org/maven2/$path")"
  [[ "$code" = "200" ]] && return 0
  if $PUBLISH; then
    echo "error: $1 needs $MAVEN_GROUP:$TABBAR_ARTIFACT:$TABBAR_VERSION on Maven Central (answer $code). Publish CYLTabBarController's Android modules first (docs/Publishing-Platforms.md, release order)." >&2
    exit 1
  fi
  echo "warning: $MAVEN_GROUP:$TABBAR_ARTIFACT:$TABBAR_VERSION is not on Maven Central (answer $code); --publish would stop here"
}

# --- npm (React Native, Mini Program) ---------------------------------------------------------------------------------
write_package_json() { # src, dst, name, dir, files...
  node - "$@" "$VERSION" "$REPO_URL" <<'JS'
const fs = require('fs');
const args = process.argv.slice(2);
const [src, dst, name, dir] = args; const repo = args.pop(), version = args.pop(); const files = args.slice(4);
const p = JSON.parse(fs.readFileSync(src, 'utf8'));
for (const k of ['private', 'scripts', 'devDependencies', 'workspaces', 'packageManager', 'release-it', 'jest', 'commitlint',
  'prettier', 'dependenciesMeta', 'create-react-native-library', 'react-native-builder-bob']) delete p[k];
Object.assign(p, {
  name, version, author: 'ChenYilong (https://github.com/ChenYilong)', files: [...files, 'LICENSE', 'README.md'],
  repository: { type: 'git', url: `git+${repo}.git`, directory: dir },   // must equal the GitHub repository (trusted publishing)
  homepage: `${repo}/tree/master/${dir}`, bugs: { url: `${repo}/issues` },
  publishConfig: { access: 'public' },
});
fs.writeFileSync(dst, JSON.stringify(p, null, 2) + '\n');
JS
}

publish_npm() { # dir, name, files...
  local dir="$1" name="$2"; shift 2
  echo "== npm $name@$VERSION"
  if npm view "$name@$VERSION" version > /dev/null 2>&1; then echo "already published: $name@$VERSION"; return 0; fi
  local out="$WORK/npm-$name"; mkdir -p "$out"
  for f in "$@"; do cp -R "$ROOT/$dir/$f" "$out/"; done
  # Local build output, tests and macOS AppleDouble files must not travel.
  rm -rf "$out/android/build" "$out/android/.gradle" "$out/android/.cxx" "$out/ios/build"
  find "$out" \( -name '__tests__' -o -name '__mocks__' -o -name '._*' -o -name '.DS_Store' \) -prune -exec rm -rf {} +
  cp "$ROOT/LICENSE" "$out/LICENSE"
  cp "$ROOT/$dir/README.md" "$out/README.md"
  write_package_json "$ROOT/$dir/package.json" "$out/package.json" "$name" "$dir" "$@"
  if [[ "$name" = "$NPM_RN" ]]; then
    # The Android part asks for the Maven artifact of this release (0.1.0 is the local version of the tracked file).
    sed -i.bak "s/io\.github\.chenyilong:cyl-collection-view-classify-menu:[0-9.]*/io.github.chenyilong:cyl-collection-view-classify-menu:$VERSION/" "$out/android/build.gradle" && rm "$out/android/build.gradle.bak"
    grep -q "cyl-collection-view-classify-menu:$VERSION" "$out/android/build.gradle"
  fi
  (cd "$out" && npm pack --dry-run 2>&1)
  $PUBLISH || { echo "dry run: nothing uploaded"; return 0; }
  if [[ -n "${NPM_TOKEN:-}" ]]; then
    # A token (the first publish, or a fallback). Written to a temporary npmrc, never to the repository.
    printf '//registry.npmjs.org/:_authToken=%s\n' "$NPM_TOKEN" > "$WORK/npmrc"
    (cd "$out" && npm publish --userconfig "$WORK/npmrc" --access public)
  elif [[ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ]]; then
    # GitHub OIDC (npm trusted publishing): needs id-token: write, npm 11.5.1 or later, and NO registry-url in setup-node.
    (cd "$out" && npm publish --access public)
  else
    need_secret NPM_TOKEN "First publish: create it (docs/Publishing-Platforms.md, npm)."
  fi
}

publish_react_native() {
  need_tabbar_on_central "React Native (Android part)"
  local dir=react-native/react-native-cyl-tag-list
  # lib/ (the compiled JavaScript and the typings) is built by react-native-builder-bob; it is not tracked, and neither is a
  # yarn.lock (the package is a workspace of its example), so the install resolves anew: YARN_ENABLE_IMMUTABLE_INSTALLS=false.
  # Dependencies' lifecycle scripts stay off (YARN_ENABLE_SCRIPTS=false); `yarn prepare` then runs only this package's bob build.
  if [[ ! -f "$dir/lib/module/index.js" ]]; then
    (cd "$dir" && { corepack enable > /dev/null 2>&1 || true; } && YARN_ENABLE_IMMUTABLE_INSTALLS=false YARN_ENABLE_SCRIPTS=false yarn install && yarn prepare)
  fi
  [[ -f "$dir/lib/module/index.js" ]] && [[ -f "$dir/lib/typescript/src/index.d.ts" ]] || { echo "error: $dir/lib was not built" >&2; exit 1; }
  publish_npm "$dir" "$NPM_RN" src lib android ios CylTagList.podspec
}

# --- Flutter (pub.dev) --------------------------------------------------------------------------------------------------
publish_flutter() {
  echo "== pub.dev $PUB_NAME@$VERSION"
  if curl -fsS "https://pub.dev/api/packages/$PUB_NAME" 2> /dev/null | grep -q "\"version\":\"$VERSION\""; then
    echo "already published: $PUB_NAME@$VERSION"; return 0
  fi
  need_tabbar_on_central "Flutter (Android part)"
  # flutter-release.sh builds the package (iOS from the SwiftPM mirror tag) and runs flutter pub publish --dry-run.
  local remote=--no-remote; $PUBLISH && remote=""
  bash scripts/flutter-release.sh "$VERSION" "$WORK/flutter" $remote
  local pkg="$WORK/flutter/cyl_tag_list"
  grep -q "cyl-collection-view-classify-menu:$VERSION" "$pkg/android/build.gradle.kts"   # flutter-release.sh set the Android core version
  $PUBLISH || { echo "dry run: nothing uploaded"; return 0; }
  # pub.dev accepts only a package that exists already (the first version is published by hand) and a GitHub OIDC token.
  [[ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ]] || { echo "error: pub.dev publishing needs the GitHub OIDC token (workflow with id-token: write). By hand: cd $pkg && dart pub publish" >&2; exit 1; }
  (cd "$pkg" && dart pub publish --force)
}

# --- Android (Maven Central through the Central Portal) -------------------------------------------------------------------
publish_android() {
  echo "== Maven Central $MAVEN_GROUP:cyl-collection-view-classify-menu:$VERSION"
  local path="$MAVEN_PATH/cyl-collection-view-classify-menu/$VERSION/cyl-collection-view-classify-menu-$VERSION.pom"
  if [[ "$(curl -s -o /dev/null -w '%{http_code}' -I "https://repo1.maven.org/maven2/$path")" = "200" ]]; then
    echo "already published: $MAVEN_GROUP:cyl-collection-view-classify-menu:$VERSION"; return 0
  fi
  need_tabbar_on_central "Android"
  if $PUBLISH; then
    need_secret MAVEN_CENTRAL_USERNAME "See docs/Publishing-Platforms.md (Maven Central)."
    need_secret MAVEN_CENTRAL_PASSWORD "See docs/Publishing-Platforms.md (Maven Central)."
    need_secret SIGNING_KEY "See docs/Publishing-Platforms.md (signing key)."
    need_secret SIGNING_PASSWORD "See docs/Publishing-Platforms.md (signing key)."
    # android/merged/library/build.gradle.kts reads SIGNING_KEY and SIGNING_PASSWORD from the environment and signs in memory.
    export SIGNING_KEY SIGNING_PASSWORD
  fi
  local mirror="${ANDROID_MIRROR:-$WORK/android}"
  # A reused mirror keeps build/ (gradle.sh excludes it from rsync): an older version must not travel in this bundle.
  rm -rf "$mirror/merged/library/build/central-staging"
  ANDROID_MIRROR="$mirror" sh android/scripts/gradle.sh merged --console=plain -PclassifymenuVersion="$VERSION" \
    :library:publishReleasePublicationToCentralRepository
  local staging="$mirror/merged/library/build/central-staging" bundle="$WORK/central-bundle.zip"
  # Only this library: the `central` repository never receives the tab bar modules; a stray path stops the upload.
  # maven-metadata.xml (and its checksums) next to the version folder is Gradle's; the zip below leaves it out.
  if (cd "$staging" && find . -type f | grep -v "/maven-metadata\.xml" | grep -v "^\./$MAVEN_PATH/cyl-collection-view-classify-menu/$VERSION/"); then
    echo "error: the Central bundle holds files outside $MAVEN_PATH/cyl-collection-view-classify-menu/$VERSION/ (listed above)" >&2; exit 1
  fi
  # Without maven-metadata.xml: the Central Portal makes its own (the same as CYLTabBarController's scripts/publish-android.sh).
  (cd "$staging" && zip -q -r "$bundle" . -x "*maven-metadata.xml*")
  unzip -Z1 "$bundle" | sed 's/^/  /'
  if ! $PUBLISH; then echo "dry run: nothing uploaded (unsigned bundle; Central refuses it without .asc files)"; return 0; fi
  for f in $(unzip -Z1 "$bundle" | grep -E '\.(aar|jar|pom|module)$'); do
    unzip -Z1 "$bundle" | grep -qx "$f.asc" || { echo "error: $f has no signature $f.asc" >&2; exit 1; }
  done
  # https://central.sonatype.org/publish/publish-portal-api/: Bearer base64(username:password); USER_MANAGED keeps the deployment in the Portal until a person presses Publish.
  local auth deployment state
  auth="$(printf '%s:%s' "$MAVEN_CENTRAL_USERNAME" "$MAVEN_CENTRAL_PASSWORD" | base64 | tr -d '\n')"
  deployment="$(curl -fsS --request POST --header "Authorization: Bearer $auth" \
    --form "bundle=@$bundle" "https://central.sonatype.com/api/v1/publisher/upload?name=CollectionViewClassifyMenu-$VERSION&publishingType=${CENTRAL_PUBLISHING_TYPE:-USER_MANAGED}")"
  echo "Central Portal deployment id: $deployment"
  for _ in $(seq 1 30); do
    state="$(curl -fsS --request POST --header "Authorization: Bearer $auth" "https://central.sonatype.com/api/v1/publisher/status?id=$deployment")"
    echo "$state" | grep -o '"deploymentState":"[A-Z_]*"' || true
    case "$state" in *'"FAILED"'*) echo "$state" >&2; exit 1 ;; *'"VALIDATED"'*|*'"PUBLISHING"'*|*'"PUBLISHED"'*) break ;; *) ;; esac
    sleep 10
  done
}

harmonyos() {
  cat << 'T'
HarmonyOS (ohpm) is published by hand from a machine with DevEco Studio; there is no non-interactive path for the key passphrase.
  1. Publish the HAR's file: dependencies first (cylanimateditem, cylbadge from CYLTabBarController), or change them to registry versions.
  2. Set the version in the HAR's oh-package.json5 to the tag and build the HAR with DevEco Studio (Build > Build HAR(s)).
  3. ohpm publish <path>/classifymenu.har   (needs ohpm config key_path and publish_id; see docs/Publishing-Platforms.md)
T
}

case "$PLATFORM" in
  android)       publish_android ;;
  react-native)  publish_react_native ;;
  mini-program)  publish_npm CrossPlatform/wechat-miniprogram/packages/cyl-tag-list-miniprogram "$NPM_MP" miniprogram_dist ;;
  flutter)       publish_flutter ;;
  harmonyos)     harmonyos ;;
  all)           failed=""
                 for p in android react-native mini-program flutter; do bash "$0" "$p" "$VERSION" "$MODE" || failed="$failed $p"; done
                 [[ -z "$failed" ]] || { echo "FAILED:$failed" >&2; exit 1; } ;;
  *) usage ;;
esac
