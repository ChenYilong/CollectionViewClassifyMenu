#!/bin/sh
# Usage: scripts/ci-screenshot-comment.sh needed|push <folder>|comment <folder> <image repo commit>
#        (in GitHub Actions, job "Screenshot comment" of ios.yml, after the "Example screenshots" job)
#   needed:  env GH_TOKEN, GITHUB_REPOSITORY, PR_NUMBER. Writes needed=true|false to GITHUB_OUTPUT.
#   push:    env IMAGE_REPO_TOKEN, PR_NUMBER, HEAD_SHA. Writes sha=<image repo commit> to GITHUB_OUTPUT.
#   comment: env GH_TOKEN, GITHUB_REPOSITORY, GITHUB_RUN_ID, GITHUB_SERVER_URL, PR_NUMBER, HEAD_SHA.
#
# [EN] Shows a pull request's example screenshots inline. The images live in the image repository
#      https://github.com/ChenYilong/ChenYilong, branch master, never in this repository (owner's rule, 2026-12-02):
#      CollectionViewClassifyMenu/docs/assets/ci-pr-<number>-<name>.png, one file per screenshot and pull request,
#      overwritten by each run. One comment per pull request is created or updated. It is needed only when the pull
#      request changes a screenshot source: a file, other than Markdown and unit tests, under CollectionViewClassifyMenu/,
#      Example/, Example-Swift/ or Example-Shared/, or this script or shrink-screenshots.py (so that a change to them
#      is tried by its own pull request). Only `push` sees IMAGE_REPO_TOKEN; it goes to git through a
#      credential helper, never into a URL, an argument, a file or the log. Never force pushes.
# [CN] 在 PR 中内嵌显示示例截图。图片放在图片仓库 https://github.com/ChenYilong/ChenYilong 的 master 分支，从不放入本仓库
#      （所有者规则，2026-12-02）：CollectionViewClassifyMenu/docs/assets/ci-pr-<编号>-<名称>.png，每个 PR 的每张截图一个文件，
#      每次运行覆盖。每个 PR 只创建或更新一条评论。仅当 PR 改动了截图来源时才需要：CollectionViewClassifyMenu/、Example/、
#      Example-Swift/ 或 Example-Shared/ 下除 Markdown 与单元测试外的文件，或本脚本与 shrink-screenshots.py（使改动它们的 PR 由自己的运行验证）。只有 `push` 能看到 IMAGE_REPO_TOKEN；它经由
#      credential helper 交给 git，从不写入 URL、参数、文件或日志。从不强制推送。
set -eu
MARKER='<!-- cvcm-example-screenshots -->'
ASSETS=CollectionViewClassifyMenu/docs/assets
RAW=https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/$ASSETS
# [EN] IMAGE_REPO_URL: tests only. [CN] IMAGE_REPO_URL 仅供测试。
IMAGE_REPO_URL=${IMAGE_REPO_URL:-https://github.com/ChenYilong/ChenYilong.git}
: "${PR_NUMBER:?}"
PREFIX="ci-pr-$PR_NUMBER-"

# [EN] The PNG files of the downloaded artifact, one path per line. [CN] 下载的 artifact 中的 PNG，每行一个路径。
shots() {
  LIST=$(find "$1" -type f -name '*.png' | LC_ALL=C sort)
  [ -n "$LIST" ] || { echo "No PNG under $1" >&2; exit 1; }
  printf '%s\n' "$LIST"
}

needed() {
  : "${GITHUB_REPOSITORY:?}" "${GITHUB_OUTPUT:?}"
  # [EN] A renamed file counts under both names. [CN] 改名文件按新旧两个路径判断。
  FILES=$(gh api --paginate "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER/files" \
    --jq '.[] | .filename, (.previous_filename // empty)')
  SOURCES=$(printf '%s\n' "$FILES" \
    | grep -E '^(CollectionViewClassifyMenu|Example|Example-Swift|Example-Shared)/|^scripts/(ci-screenshot-comment\.sh|shrink-screenshots\.py)$' \
    | grep -vE '\.md$|^(Example|Example-Swift)/[^/]*Tests/|^Example-Shared/TestSupport/' || true)
  if [ -z "$SOURCES" ]; then
    echo "No screenshot source changed; nothing to push or comment."
    echo "needed=false" >> "$GITHUB_OUTPUT"
  else
    echo "needed=true" >> "$GITHUB_OUTPUT"
  fi
}

push() {
  : "${HEAD_SHA:?}" "${GITHUB_OUTPUT:?}"
  [ -n "${IMAGE_REPO_TOKEN:-}" ] || { echo "::error::The secret SWIFT_MIRROR_TOKEN is empty; nothing pushed."; exit 1; }
  SHOTS=$(shots "$1")
  CLONE=$(mktemp -d "${TMPDIR:-/tmp}/cvcm-images.XXXXXX")
  trap 'rm -rf "$CLONE"' EXIT
  export GIT_TERMINAL_PROMPT=0
  # [EN] The image repository is large (about 3 GB of files): clone anonymously, without blobs, and check out only this
  #      pull request's files. [CN] 图片仓库很大（约 3 GB 文件）：匿名克隆、不下载 blob，只检出本 PR 的文件。
  git -c http.version=HTTP/1.1 clone -q --depth 1 --filter=blob:none --no-checkout --single-branch --branch master \
    "$IMAGE_REPO_URL" "$CLONE/repo" >&2
  git -C "$CLONE/repo" sparse-checkout set --no-cone "/$ASSETS/$PREFIX*" >&2
  git -C "$CLONE/repo" checkout -q master >&2
  ATTEMPT=1
  while :; do
    BASE=$(git -C "$CLONE/repo" rev-parse HEAD)
    mkdir -p "$CLONE/repo/$ASSETS"
    printf '%s\n' "$SHOTS" | while IFS= read -r FILE; do
      cp "$FILE" "$CLONE/repo/$ASSETS/$PREFIX$(basename "$FILE")"
    done
    git -C "$CLONE/repo" add -A -- "$ASSETS" >&2
    if git -C "$CLONE/repo" diff --cached --quiet; then
      echo "No image changed; nothing to push."
      break
    fi
    git -C "$CLONE/repo" -c user.name='github-actions[bot]' \
      -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
      commit -q -m "chore(ci): example screenshots of CollectionViewClassifyMenu PR $PR_NUMBER at $HEAD_SHA" >&2
    # shellcheck disable=SC2016 # git's shell expands the variable, so the value is never in an argument
    if git -C "$CLONE/repo" -c http.version=HTTP/1.1 -c credential.helper= \
      -c credential.helper='!f() { echo username=x-access-token; echo "password=$IMAGE_REPO_TOKEN"; }; f' \
      push -q origin HEAD:master >&2; then
      break
    fi
    # [EN] Same remote head: the push was refused (no access, branch protection). A new head: another run was first.
    # [CN] 远端提交未变：推送被拒绝（无权限、分支保护）。远端已前进：另一个运行先推送了。
    git -C "$CLONE/repo" -c http.version=HTTP/1.1 fetch -q origin master >&2
    if [ "$(git -C "$CLONE/repo" rev-parse FETCH_HEAD)" = "$BASE" ]; then
      echo "::error::ChenYilong/ChenYilong refused the push (token access or branch protection); nothing pushed."
      exit 1
    fi
    if [ "$ATTEMPT" -ge 3 ]; then
      echo "::error::The push lost the race $ATTEMPT times; nothing pushed."
      exit 1
    fi
    ATTEMPT=$((ATTEMPT + 1))
    git -C "$CLONE/repo" reset -q --hard "$BASE" >&2
    git -C "$CLONE/repo" -c http.version=HTTP/1.1 pull -q --ff-only origin master >&2
  done
  SHA=$(git -C "$CLONE/repo" rev-parse HEAD)
  echo "Image repository commit: $SHA"
  echo "sha=$SHA" >> "$GITHUB_OUTPUT"
}

comment() {
  : "${GITHUB_REPOSITORY:?}" "${GITHUB_RUN_ID:?}" "${GITHUB_SERVER_URL:?}" "${HEAD_SHA:?}"
  IMAGE_SHA=$2
  SHOTS=$(shots "$1")
  # [EN] Four images per row. [CN] 每行四张。
  TABLE=$(printf '%s\n' "$SHOTS" | {
    COLUMN=0
    echo '<table>'
    while IFS= read -r FILE; do
      NAME=$(basename "$FILE" .png)
      if [ "$COLUMN" = 0 ]; then echo '<tr>'; fi
      echo "<td><img src=\"$RAW/$PREFIX$NAME.png\" width=\"180\" alt=\"$NAME\"><br>$NAME</td>"
      COLUMN=$(((COLUMN + 1) % 4))
      if [ "$COLUMN" = 0 ]; then echo '</tr>'; fi
    done
    if [ "$COLUMN" != 0 ]; then echo '</tr>'; fi
    echo '</table>'
  })
  BODY="$MARKER
### Example screenshots

Commit $HEAD_SHA, [run $GITHUB_RUN_ID]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID).

$TABLE

The image links follow \`master\` of ChenYilong/ChenYilong and are not pinned to a commit: a later run overwrites them. They are shrunk to at most 603 px wide; full size is in the \`example-screenshots\` artifact of the run. Images of this run: [$IMAGE_SHA](https://github.com/ChenYilong/ChenYilong/commit/$IMAGE_SHA)."

  IDS=$(gh api --paginate "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$MARKER\"))) | .id")
  ID=$(printf '%s\n' "$IDS" | head -n 1)
  if [ -n "$ID" ]; then
    gh api --method PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$ID" -f body="$BODY" > /dev/null
    echo "Updated comment $ID"
  else
    gh api --method POST "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$BODY" > /dev/null
    echo "Created the comment"
  fi
}

case "${1:-}" in
  needed) needed ;;
  push) push "${2:?folder}" ;;
  comment) comment "${2:?folder}" "${3:?image repo commit}" ;;
  *) echo "usage: $0 needed|push <folder>|comment <folder> <image repo commit>" >&2; exit 2 ;;
esac
