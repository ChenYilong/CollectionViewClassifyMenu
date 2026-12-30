#!/bin/sh
# Usage: scripts/ci-screenshot-comment.sh     (in GitHub Actions, after the "Example screenshots" job of ios.yml)
#   env: GH_TOKEN, GITHUB_REPOSITORY, GITHUB_RUN_ID, GITHUB_SERVER_URL, PR_NUMBER, HEAD_SHA
#
# [EN] Creates or updates the one pull request comment that says where the run's example screenshots are: the run page
#      and the `example-screenshots` artifact. No image is committed or embedded (docs/CI-CD.md). It comments only when
#      the pull request changes a screenshot source: a file, other than Markdown and unit tests, under
#      CollectionViewClassifyMenu/, Example/, Example-Swift/ or Example-Shared/.
# [CN] 创建或更新唯一的一条 PR 评论，指出本次运行的示例截图位置：运行页面与 `example-screenshots` artifact。不提交也不内嵌任何
#      图片（docs/CI-CD.md）。仅当 PR 改动了截图来源时评论：CollectionViewClassifyMenu/、Example/、Example-Swift/ 或
#      Example-Shared/ 下除 Markdown 与单元测试外的文件。
set -eu
: "${GITHUB_REPOSITORY:?}" "${GITHUB_RUN_ID:?}" "${GITHUB_SERVER_URL:?}" "${PR_NUMBER:?}" "${HEAD_SHA:?}"
MARKER='<!-- cvcm-example-screenshots -->'

# [EN] A renamed file counts under both names. [CN] 改名文件按新旧两个路径判断。
FILES=$(gh api --paginate "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER/files" \
  --jq '.[] | .filename, (.previous_filename // empty)')
SOURCES=$(printf '%s\n' "$FILES" \
  | grep -E '^(CollectionViewClassifyMenu|Example|Example-Swift|Example-Shared)/' \
  | grep -vE '\.md$|^(Example|Example-Swift)/[^/]*Tests/|^Example-Shared/TestSupport/' || true)
if [ -z "$SOURCES" ]; then
  echo "No screenshot source changed; no comment."
  exit 0
fi

BODY=$(cat <<BODY_END
$MARKER
### Example screenshots

Commit $HEAD_SHA: download the \`example-screenshots\` artifact from [run $GITHUB_RUN_ID]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID).
BODY_END
)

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
