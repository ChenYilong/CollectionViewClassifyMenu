#!/usr/bin/env bash
# Usage: scripts/check-self-links.sh [file ...]   (default: README.md and the integration skill)
# [EN] A raw URL into this repository's master (the one-line skill install) must name a file that exists here, so a move
#      cannot leave it at a 404. Offline. [CN] 指向本仓库 master 的 raw 链接（一行安装技能）必须对应仓库中存在的文件，
#      避免移动文件后链接变成 404。不联网。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -eq 0 ]]; then set -- README.md docs/instructions/skills/integrate-collectionviewclassifymenu/SKILL.md; fi
for f in "$@"; do
  [[ -f "$f" ]] || { echo "error: input file $f is missing" >&2; exit 1; }
done
PREFIX='https://raw.githubusercontent.com/ChenYilong/CollectionViewClassifyMenu/master/'
COUNT=0
BAD=0
while IFS= read -r url; do
  [[ -n "$url" ]] || continue
  COUNT=$((COUNT + 1))
  path="${url#"$PREFIX"}"
  if [[ ! -f "$path" ]]; then
    echo "error: $url names no file of this repository" >&2
    BAD=1
  fi
done < <(grep -ohE "${PREFIX}[A-Za-z0-9._/-]+" "$@" | sort -u || true)
[[ "$BAD" -eq 0 ]] || exit 1
[[ "$COUNT" -gt 0 ]] || { echo "error: no self links found in: $*" >&2; exit 1; }
echo "OK: $COUNT self links name existing files"
