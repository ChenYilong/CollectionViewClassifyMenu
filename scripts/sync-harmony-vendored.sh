#!/usr/bin/env bash
# Usage: scripts/sync-harmony-vendored.sh [--check]
#
# [EN] Copies CYLTabBarController's HarmonyOS modules (CrossPlatform/harmonyos-cyltabbar/<module>) into harmony/<module> at the
#      release pinned in harmony/cyltabbar.pin ("<tag> <commit>"), unchanged: the tracked files of that commit (sparse partial fetch + git archive, so no
#      build output, oh_modules or AppleDouble files). Each harmony/<module>/VENDORED.md is this repository's own note: it is kept,
#      only its commit is moved to the pin. cyldeallocblockexecutor comes from the tab bar's copy too, so the chain has one pin.
#      --check exits 1 when a module differs from the pinned commit (VENDORED.md and ohpm's oh-package-lock.json5 are not compared).
#      CYL_TAB_BAR_REPO: another clone URL or path (default: GitHub).
# [CN] 把 CYLTabBarController 的 HarmonyOS 模块（CrossPlatform/harmonyos-cyltabbar/<模块>）按 harmony/cyltabbar.pin（"<tag> <提交>"）原样复制到
#      harmony/<模块>：该提交的已跟踪文件（git archive，不含构建产物、oh_modules、AppleDouble 文件）。每个 harmony/<模块>/VENDORED.md 是本仓库
#      自己的说明：保留，只把其中的提交改为固定提交。cyldeallocblockexecutor 也取自 tab bar 的副本，整条依赖链只有一个固定提交。
#      --check：任一模块与固定提交不同时退出码为 1（不比较 VENDORED.md 与 ohpm 生成的 oh-package-lock.json5）。
set -euo pipefail
cd "$(dirname "$0")/.."
MODULES=(cylanimateditem cylanimateditem_lottie cylanimateditem_pag cylanimateditem_rive cylanimateditemrive cylbadge
  cyldeallocblockexecutor cyltabbar cylutils)
read -r TAG SHA < harmony/cyltabbar.pin
# [EN] A checkout with CRLF line ends (Windows, core.autocrlf) leaves a carriage return on the commit: "invalid refspec".
# [CN] CRLF 换行的检出（Windows，core.autocrlf）会在提交号末尾留下回车符，导致 "invalid refspec"。
SHA="${SHA%$'\r'}"
REPO="${CYL_TAB_BAR_REPO:-https://github.com/ChenYilong/CYLTabBarController.git}"
CHECK=false; [[ "${1:-}" = "--check" ]] && CHECK=true

WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-harmony-sync.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
# [EN] Only the HarmonyOS folder of the pinned commit is downloaded: a partial fetch (no file contents) of that one commit,
#      then a sparse checkout of CrossPlatform/harmonyos-cyltabbar, which fetches just its files. The HarmonyOS modules are not
#      in the slim mirror CYLTabBarController-Swift, and a full fetch of the commit took more than ten minutes
#      (docs/instructions/dependencies.md, "Depend on the slim -Swift mirrors").
# [CN] 只下载固定提交中的 HarmonyOS 目录：对该提交做不含文件内容的部分获取，再稀疏检出 CrossPlatform/harmonyos-cyltabbar，只取其中的文件。
#      HarmonyOS 模块不在瘦身镜像 CYLTabBarController-Swift 中；完整获取该提交曾耗时十多分钟。
git -c http.version=HTTP/1.1 init -q "$WORK/repo"
# [EN] The files are compared byte for byte with this repository's, so the temporary checkout keeps the commit's own line
#      ends: with core.autocrlf=true in the user's or the system's git settings (Git for Windows' default) every text file
#      came out with CRLF, --check reported it as different from an LF working file, and a sync would have copied CRLF
#      files into the repository (PR #74 review).
# [CN] 这些文件要与本仓库的文件逐字节比较，所以临时检出保留该提交原有的换行：用户或系统的 git 设置为 core.autocrlf=true（Git for Windows
#      的默认值）时，每个文本文件检出后都是 CRLF，--check 会报告它与 LF 的工作文件不同，同步还会把 CRLF 文件复制进本仓库。
git -C "$WORK/repo" config core.autocrlf false
git -C "$WORK/repo" config core.eol lf
git -C "$WORK/repo" -c http.version=HTTP/1.1 fetch -q --depth 1 --filter=blob:none "$REPO" "$SHA"
# [EN] The pattern goes in on standard input: Git Bash on Windows rewrites an argument that starts with "/" into a Windows
#      path ("C:/Program Files/Git/CrossPlatform/..."), so the pattern matched nothing and the checkout was empty (PR #74 review).
# [CN] 模式经标准输入传入：Windows 的 Git Bash 会把以 "/" 开头的参数改写成 Windows 路径，导致该模式匹配不到任何文件、检出为空。
printf '%s\n' '/CrossPlatform/harmonyos-cyltabbar/' | git -C "$WORK/repo" sparse-checkout set --no-cone --stdin
# [EN] The checkout downloads the folder's files on demand; a dropped connection ("early EOF", 2026-12-09) is retried.
# [CN] checkout 按需下载该目录的文件；连接中断（2026-12-09 出现 "early EOF"）时重试。
for attempt in 1 2 3; do
  git -C "$WORK/repo" -c http.version=HTTP/1.1 -c advice.detachedHead=false checkout -q "$SHA" && break
  [[ "$attempt" = 3 ]] && { echo "sync-harmony-vendored: checkout of $SHA failed 3 times" >&2; exit 1; }
  echo "sync-harmony-vendored: checkout failed (attempt $attempt), retrying" >&2
  sleep 5
done
mkdir "$WORK/out"
# [EN] The tracked files only (no build output, oh_modules or AppleDouble files), copied from the sparse checkout. Not
#      `git archive`: in a partial clone it fetches more objects on demand, and that fetch failed twice (2026-12-09,
#      "could not fetch ... from promisor remote" for .agents/skills.json, outside the folder).
# [CN] 只取受跟踪的文件（不含构建产物、oh_modules 或 AppleDouble 文件），从稀疏检出复制。不用 `git archive`：在部分克隆中它会按需
#      再获取对象，2026-12-09 两次失败（目录外的 .agents/skills.json："could not fetch ... from promisor remote"）。
git -C "$WORK/repo" ls-files -z -- CrossPlatform/harmonyos-cyltabbar | (cd "$WORK/repo" && tar --null -T - -cf -) | tar -x -C "$WORK/out"
SRC="$WORK/out/CrossPlatform/harmonyos-cyltabbar"

STATUS=0
for m in "${MODULES[@]}"; do
  [[ -d "$SRC/$m" ]] || { echo "error: $m is not in CYLTabBarController $TAG" >&2; exit 1; }
  if $CHECK; then
    # [EN] --strip-trailing-cr: this checkout's own working files have CRLF line ends when core.autocrlf is true; that is
    #      not a difference from the pinned commit.
    # [CN] --strip-trailing-cr：core.autocrlf 为 true 时，本检出自己的工作文件是 CRLF 换行；这不算与固定提交不同。
    if ! diff -r -q --strip-trailing-cr -x VENDORED.md -x oh-package-lock.json5 -x 'oh_modules' -x 'build' -x '.test' -x BuildProfile.ets -x '._*' -x '.DS_Store' \
         "$SRC/$m" "harmony/$m"; then
      echo "warning: harmony/$m differs from CYLTabBarController $TAG ($SHA)"; STATUS=1
    fi
    grep -q "$SHA" "harmony/$m/VENDORED.md" || { echo "warning: harmony/$m/VENDORED.md does not name $SHA"; STATUS=1; }
    continue
  fi
  note="$WORK/VENDORED-$m.md"
  cp "harmony/$m/VENDORED.md" "$note"
  old=$(grep -m1 -oE '[0-9a-f]{40}' "$note" | head -1 || true)
  rm -rf "harmony/$m"
  cp -R "$SRC/$m" "harmony/$m"
  cp "$note" "harmony/$m/VENDORED.md"
  [[ -n "$old" && "$old" != "$SHA" ]] && sed -i.bak "s/$old/$SHA/g" "harmony/$m/VENDORED.md" && rm "harmony/$m/VENDORED.md.bak"
  echo "harmony/$m <- CYLTabBarController $TAG ($SHA)"
done
$CHECK && { [[ $STATUS -eq 0 ]] && echo "OK: ${MODULES[*]} match CYLTabBarController $TAG ($SHA)"; exit $STATUS; }
exit 0
