#!/bin/sh
# Usage: scripts/pod-lint.sh {lib|version|check-tag <tag>|bump <version>|push} [pod options]
set -eu
cd "$(dirname "$0")/.."
export XCODE_XCCONFIG_FILE="$PWD/scripts/pod-lint.xcconfig"
PODSPEC=CollectionViewClassifyMenu.podspec

pod_version() {
  sed -n 's/^[[:space:]]*s\.version[[:space:]]*=[[:space:]]*["'\'']\([^"'\'']*\)["'\''].*/\1/p' "$PODSPEC" | head -n 1
}

version=$(pod_version)
if [ -z "$version" ]; then
  echo "error: no version in $PODSPEC" >&2
  exit 1
fi

command=${1:-lib}
if [ "$#" -gt 0 ]; then shift; fi
case "$command" in
  version)
    echo "$version"
    ;;
  check-tag)
    tag=${1:?usage: scripts/pod-lint.sh check-tag <tag>}
    if [ "$tag" != "$version" ]; then
      echo "error: tag $tag does not match podspec version $version" >&2
      exit 1
    fi
    echo "Tag $tag matches $PODSPEC"
    ;;
  bump)
    next=${1:?usage: scripts/pod-lint.sh bump <major.minor.patch>}
    if ! printf '%s\n' "$next" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
      echo "error: expected a version such as 0.1.0, got $next" >&2
      exit 1
    fi
    tmp=$(mktemp "${PODSPEC}.XXXXXX")
    trap 'rm -f "$tmp"' EXIT HUP INT TERM
    sed "s/^\\([[:space:]]*s\\.version[[:space:]]*=[[:space:]]*['\"]\\)[^'\"]*\\(['\"]\\)/\\1$next\\2/" "$PODSPEC" > "$tmp"
    if [ "$(grep -c "s.version[[:space:]]*=[[:space:]]*['\"]${next}['\"]" "$tmp")" -ne 1 ]; then
      echo "error: could not update the unique podspec version" >&2
      exit 1
    fi
    mv "$tmp" "$PODSPEC"
    echo "Updated $PODSPEC: $version → $next. Commit and tag the release before pushing."
    ;;
  lib)
    # The podspec depends on CYLAnimatedItem, which is not on the trunk yet. Lint against the
    # CYL_ANIMATED_ITEM pin in Example/Podfile, whether it is a commit or a tag. `--include-podspecs`
    # treats each included podspec as a local pod, so fetch its full source checkout and LICENSE.
    pin=$(sed -n "/^CYL_ANIMATED_ITEM = {/,/}/ {
      s/.*:commit => '\\([^']*\\)'.*/commit \\1/p
      s/.*:tag => '\\([^']*\\)'.*/tag \\1/p
    }" Example/Podfile | head -n 1)
    if [ -z "$pin" ]; then
      echo "error: no CYL_ANIMATED_ITEM commit or tag in Example/Podfile" >&2
      exit 1
    fi
    pin_type=${pin%% *}
    pin_value=${pin#* }
    case "$pin_type" in
      commit)
        ref=$pin_value
        ;;
      tag)
        ref="refs/tags/$pin_value"
        ;;
      *)
        echo "error: unsupported CYL_ANIMATED_ITEM pin in Example/Podfile: $pin" >&2
        exit 1
        ;;
    esac
    dir=$(mktemp -d "${TMPDIR:-/tmp}/cyl-pod-lint.XXXXXX")
    trap 'rm -rf "$dir"' EXIT HUP INT TERM
    git -C "$dir" init --quiet
    # [EN] HTTP/1.1 first (docs/instructions/git.md): HTTP/2 streams were cancelled on this large repository.
    # [CN] 优先用 HTTP/1.1（docs/instructions/git.md）：HTTP/2 的流曾在这个大仓库上被取消。
    git -C "$dir" -c http.version=HTTP/1.1 fetch --quiet --depth 1 https://github.com/ChenYilong/CYLTabBarController.git "$ref"
    git -C "$dir" checkout --quiet --force FETCH_HEAD
    # CYLAnimatedItem brings CYLBadge and CYLUtils (same checkout); CYLUtils needs CYLDeallocBlockExecutor ~> 1.4, which
    # the trunk serves (1.4.0), so it needs no local podspec.
    pod lib lint "$PODSPEC" --allow-warnings \
      --include-podspecs="{$dir/CYLAnimatedItem.podspec,$dir/CYLBadge.podspec,$dir/CYLUtils.podspec}" "$@"
    ;;
  push)
    if ! git -c http.version=HTTP/1.1 ls-remote --exit-code --tags origin "refs/tags/$version" >/dev/null; then
      echo "error: tag $version is not available on origin" >&2
      exit 1
    fi
    pod trunk push "$PODSPEC" --allow-warnings "$@"
    ;;
  *)
    echo "usage: scripts/pod-lint.sh {lib|version|check-tag <tag>|bump <version>|push} [pod options]" >&2
    exit 2
    ;;
esac
