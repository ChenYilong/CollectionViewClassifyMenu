#!/usr/bin/env bash
# Fails when a tracked file holds a merge conflict marker. CI runs it in the Localization workflow (Ubuntu, never queued behind the macOS jobs).
# [CN] 受版本控制的文件含有合并冲突标记时失败。CI 在 Localization 工作流中运行（Ubuntu，不会排在 macOS 任务后面）。
# A line of "=======" alone is normal Markdown, so only the other three markers count.
# Usage: scripts/check-conflict-markers.sh [directory of a git repository]
set -euo pipefail
cd "$(git -C "${1:-.}" rev-parse --show-toplevel)"
found=$(git grep -nIE '^(<{7}|>{7}|\|{7})( |$)' || true)
if [ -n "$found" ]; then
  echo "Merge conflict markers:"
  echo "$found"
  exit 1
fi
echo "OK: no merge conflict markers."
