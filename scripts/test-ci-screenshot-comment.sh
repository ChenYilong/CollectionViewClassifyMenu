#!/bin/sh
# Usage: sh scripts/test-ci-screenshot-comment.sh
# [EN] Runs scripts/ci-screenshot-comment.sh with a stand-in `gh` (no network). [CN] 用假 gh 运行评论脚本（不联网）。
set -eu
cd "$(dirname "$0")/.."
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cvcm-comment.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
cat > "$WORK/gh" <<'GH'
#!/bin/sh
case "$*" in
  *"/pulls/7/files"*) printf '%s\n' "$FAKE_FILES" ;;
  *"--method PATCH"*) echo "PATCH $*" >> "$FAKE_LOG" ;;
  *"--method POST"*) echo "POST $*" >> "$FAKE_LOG" ;;
  *"/issues/7/comments"*) [ -z "$FAKE_IDS" ] || printf '%s\n' "$FAKE_IDS" ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
GH
chmod +x "$WORK/gh"

# Usage: check <name> <changed files> <existing comment ids> <expected first log words, empty: none>
check() {
  : > "$WORK/log"
  FAKE_FILES=$2 FAKE_IDS=$3 FAKE_LOG="$WORK/log" PATH="$WORK:$PATH" GITHUB_REPOSITORY=o/r GITHUB_RUN_ID=5 \
    GITHUB_SERVER_URL=https://github.com PR_NUMBER=7 HEAD_SHA=abc123 sh scripts/ci-screenshot-comment.sh > /dev/null
  GOT=$(head -n 1 "$WORK/log" | cut -d' ' -f1-4)
  if [ "$GOT" != "$4" ]; then echo "FAIL $1: got '$GOT', want '$4'"; exit 1; fi
  echo "ok $1"
}

NEW="POST api --method POST"
check "library source creates" "CollectionViewClassifyMenu/Class/A.m" "" "$NEW"
check "body names artifact and run" "Example/CYLMenuExample/A.swift" "" "$NEW"
grep -qF 'example-screenshots` artifact from [run 5](https://github.com/o/r/actions/runs/5)' "$WORK/log"
grep -qF '<!-- cvcm-example-screenshots -->' "$WORK/log"
check "existing comment is updated once" "Example-Swift/CYLTagEditorExample/A.swift" "11
12" "PATCH api --method PATCH"
grep -qF 'issues/comments/11 ' "$WORK/log"
check "documents, tests, workflows: none" "Example/README.md
Example/CYLMenuExampleTests/A.swift
Example-Swift/CYLTagEditorExampleTests/A.swift
Example-Shared/TestSupport/A.swift
.github/workflows/ios.yml" "" ""
