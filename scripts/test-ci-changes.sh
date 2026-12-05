#!/bin/bash
# Usage: scripts/test-ci-changes.sh [<directory holding ci-changes.sh and ci-docs-only.sh>]
#
# [EN] Tests the documents-only decision (scripts/ci-changes.sh) on small throw-away repositories: each case builds a history,
#      names the green commits through CI_GREEN_SHAS (no GitHub API), runs the decision and compares it with the expected
#      `code=` value. Exits 1 when a case fails. Cases a-c come from CYLSearchViewController's report (2026-12-03); the others
#      cover the rules of docs/instructions/ci-cd.md (pull requests by their own changes, renames, the safety floor).
# [CN] 在临时小仓库上测试只改文档的判定（scripts/ci-changes.sh）：每个用例构造一段历史，用 CI_GREEN_SHAS 指定绿色提交（不调用
#      GitHub API），运行判定并与期望的 `code=` 比较。有用例失败时退出码为 1。用例 a-c 来自 CYLSearchViewController 的报告（2026-12-03），
#      其余用例覆盖 docs/instructions/ci-cd.md 的规则（PR 按自身改动判断、重命名、安全底线）。
set -uo pipefail

SRC="$(cd "${1:-$(dirname "$0")}" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-ci-changes-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
PASS=0
FAIL=0

# Usage: new_repo <name>. Creates a repository with the two scripts, a source file and a README, one commit (prints nothing).
new_repo() {
    R="$WORK/$1"
    mkdir -p "$R/scripts" "$R/src" "$R/docs"
    cp "$SRC/ci-changes.sh" "$SRC/ci-docs-only.sh" "$R/scripts/"
    echo "let a = 1" > "$R/src/a.swift"
    echo "# readme" > "$R/README.md"
    git -C "$R" init -q -b master
    git -C "$R" add -A
    commit "base"
}

# Usage: commit <message>. Commits everything in $R and prints nothing.
commit() {
    git -C "$R" add -A
    git -C "$R" -c user.email=t@t -c user.name=t commit -q --allow-empty -m "$1"
}

sha() { git -C "$R" rev-parse "${1:-HEAD}"; }

# Usage: expect <case> <expected true|false> [<event> [<before> [<base>]]]; green commits in $GREEN_LIST.
expect() {
    local got
    got="$(cd "$R" && CI_GREEN_SHAS="$GREEN_LIST" GITHUB_REPOSITORY=test/test GITHUB_EVENT_NAME="${3:-push}" \
        BEFORE="${4:-}" HEAD_SHA="$(sha)" BASE_SHA="${5:-}" bash scripts/ci-changes.sh test.yml 2> "$WORK/reason")"
    if [ "$got" = "code=$2" ]; then
        PASS=$((PASS + 1)); echo "PASS $1 ($got)"
    else
        FAIL=$((FAIL + 1)); echo "FAIL $1: expected code=$2, got ${got:-nothing} -- $(cat "$WORK/reason")"
    fi
}

# a. A merge commit whose files equal a green pull request head: skip.
new_repo a; M0=$(sha)
git -C "$R" checkout -q -b feature; echo "let b = 2" >> "$R/src/a.swift"; commit "code"; P1=$(sha)
git -C "$R" checkout -q master; git -C "$R" -c user.email=t@t -c user.name=t merge -q --no-ff feature -m "merge"
GREEN_LIST="$M0 $P1"; expect "a: merge commit identical to the green pull request head" false push "$M0"

# b. The merge commit has no green run, its second parent is green, a documents commit on top: skip.
new_repo b; M0=$(sha)
git -C "$R" checkout -q -b feature; echo "let b = 2" >> "$R/src/a.swift"; commit "code"; P1=$(sha)
git -C "$R" checkout -q master; git -C "$R" -c user.email=t@t -c user.name=t merge -q --no-ff feature -m "merge"; M=$(sha)
echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST="$M0 $P1"; expect "b: documents on a merge whose second parent is green" false push "$M"

# c. The base branch gained code before the merge: run.
new_repo c; M0=$(sha)
git -C "$R" checkout -q -b feature; echo "let b = 2" >> "$R/src/a.swift"; commit "code"; P1=$(sha)
git -C "$R" checkout -q master; echo "let c = 3" > "$R/src/c.swift"; commit "base code"
git -C "$R" -c user.email=t@t -c user.name=t merge -q --no-ff feature -m "merge"; M=$(sha)
echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST="$M0 $P1"; expect "c: the base gained untested code before the merge" true push "$M"

# d. Documents on a green commit: skip.
new_repo d; G=$(sha); echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST="$G"; expect "d: documents on a green commit" false push "$G"

# e. Code on a green commit: run.
new_repo e; G=$(sha); echo "let b = 2" >> "$R/src/a.swift"; commit "code"
GREEN_LIST="$G"; expect "e: code on a green commit" true push "$G"

# f. A commit with no change at all on a green commit (empty diff): skip.
new_repo f; G=$(sha); commit "empty"
GREEN_LIST="$G"; expect "f: no change since the green commit (empty diff)" false push "$G"

# g. The nearest green commit differs by code, an older green commit has the same files: skip.
new_repo g; G1=$(sha); echo "let b = 2" >> "$R/src/a.swift"; commit "code"; X=$(sha)
git -C "$R" -c user.email=t@t -c user.name=t revert --no-edit HEAD > /dev/null
GREEN_LIST="$G1 $X"; expect "g: older green commit identical, nearer one differs by code" false push "$X"

# h. Safety floor: documents on code that no green run tested: run.
new_repo h; G=$(sha); echo "let b = 2" >> "$R/src/a.swift"; commit "code"; X=$(sha); echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST="$G"; expect "h: documents on untested code" true push "$X"

# i. A pull request that changes only documents since its merge base, base not green: skip (existing rule).
new_repo i; B=$(sha); git -C "$R" checkout -q -b feature; echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST=""; expect "i: pull request with documents only" false pull_request "" "$B"

# j. A pull request that moves a script into docs/: run (no rename detection).
new_repo j; B=$(sha); git -C "$R" checkout -q -b feature; git -C "$R" mv src/a.swift docs/a.swift; commit "move"
GREEN_LIST="$B"; expect "j: code moved into docs/" true pull_request "" "$B"

# k. A manual run: always run.
new_repo k; G=$(sha); echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST="$G"; expect "k: manual run" true workflow_dispatch "$G"

# l. No green commit at all, documents push: run (the existing rule for pushes is kept).
new_repo l; G=$(sha); echo "more" >> "$R/README.md"; commit "docs"
GREEN_LIST=""; expect "l: no green commit at all (push)" true push "$G"

echo "passed: $PASS, failed: $FAIL"
[ "$FAIL" -eq 0 ]
