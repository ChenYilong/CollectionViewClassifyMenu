#!/usr/bin/env bash
# Usage: scripts/check-action-pins.sh [workflow dir]
# [EN] Every `uses:` of a workflow names a 40-hex commit (githubactions:S7637: a tag can be moved); local (./) actions are
#      exempt. [CN] workflow 中每个 `uses:` 都指向 40 位提交号（githubactions:S7637：标签可被移动）；本地（./）action 除外。
set -euo pipefail
cd "$(dirname "$0")/.."
DIR="${1:-.github/workflows}"
BAD=$(grep -rnE '^[[:space:]]*(- )?uses:' "$DIR" | grep -vE 'uses:[[:space:]]+(\./|[^@[:space:]]+@[0-9a-f]{40}([[:space:]]|$))' || true)
if [[ -n "$BAD" ]]; then
  echo "error: actions not pinned to a commit:" >&2
  echo "$BAD" >&2
  exit 1
fi
echo "OK: every action is pinned to a commit"
