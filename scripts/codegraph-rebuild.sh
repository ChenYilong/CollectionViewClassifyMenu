#!/bin/sh
# Full CodeGraph rebuild for the repository root and every platform folder.
# Each folder gets its own .codegraph/ index. A folder without an index is initialised first,
# then indexed from scratch. Run from anywhere inside the repository.
# Usage: scripts/codegraph-rebuild.sh
# Set CODEGRAPH to use another codegraph binary.
set -u

CG="${CODEGRAPH:-codegraph}"
ROOT="$(git rev-parse --show-toplevel)" || exit 1
failed=0

if ! command -v "$CG" >/dev/null 2>&1; then
  echo "codegraph not found. Install it or set CODEGRAPH to its path." >&2
  exit 1
fi

rebuild() {
  dir="$1"
  if [ ! -d "$dir" ]; then
    echo "skip: $dir does not exist"
    return 0
  fi
  if [ -d "$dir/.codegraph" ]; then
    echo "== full rebuild: $dir"
    "$CG" index "$dir" || { echo "FAILED: $dir" >&2; failed=1; return 0; }
  else
    echo "== init and index: $dir"
    "$CG" init -y "$dir" || { echo "FAILED: $dir" >&2; failed=1; return 0; }
  fi
  "$CG" status "$dir" | grep -E 'Files:|Nodes:|up to date|Not initialized|⚠' || true
}

cd "$ROOT" || exit 1
rebuild "."
for dir in \
  CollectionViewClassifyMenu Example Example-Swift Example-Shared TagCollectionView \
  android flutter harmony react-native CrossPlatform
do
  rebuild "$dir"
done

if [ "$failed" -ne 0 ]; then
  echo "One or more CodeGraph rebuilds failed." >&2
fi
exit "$failed"
