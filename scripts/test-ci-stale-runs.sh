#!/bin/bash
# Usage: scripts/test-ci-stale-runs.sh [<directory holding ci-stale-runs.sh and ci-docs-only.sh>]
#
# [EN] Tests which superseded runs scripts/ci-stale-runs.sh lists, on a throw-away repository and with a fake `gh` that answers
#      from JSON files (no GitHub API; needs `jq`). Each case gives the jobs of the head's run and expects the superseded run
#      to be kept or listed. Exits 1 when a case fails. The cases come from the review of PR #74 (item 13, second and third round).
# [CN] 在临时仓库上、用读取 JSON 文件作答的假 `gh`（不调用 GitHub API；需要 `jq`）测试 scripts/ci-stale-runs.sh 列出哪些被取代的运行。
#      每个用例给出 head 运行的 job，并期望被取代的运行被保留或被列出。有用例失败时退出码为 1。用例来自 PR #74 的 review（第 13 项、第二轮与第三轮）。
set -uo pipefail

SRC="$(cd "${1:-$(dirname "$0")}" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-ci-stale-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
PASS=0
FAIL=0
REPO_DIR="$WORK/repo"
API="$WORK/api"
mkdir -p "$REPO_DIR/scripts" "$REPO_DIR/src" "$REPO_DIR/docs" "$API" "$WORK/bin"
cp "$SRC/ci-stale-runs.sh" "$SRC/ci-docs-only.sh" "$REPO_DIR/scripts/"

# The fake gh: `gh api [-X POST] <path> [--jq <filter>]`. The answer is the file named after the path; a POST is recorded.
cat > "$WORK/bin/gh" << 'FAKE'
#!/bin/bash
shift
method=GET; path=""; filter="."
while [ "$#" -gt 0 ]; do
    case "$1" in
        -X) method=$2; shift 2 ;;
        --jq) filter=$2; shift 2 ;;
        *) path=$1; shift ;;
    esac
done
if [ "$method" = POST ]; then echo "$path" >> "$CYL_FAKE_API/posts"; exit 0; fi
file="$CYL_FAKE_API/$(printf '%s' "$path" | tr -c 'A-Za-z0-9\n' '_')"
[ -f "$file" ] || exit 1
jq -r "$filter" "$file"
FAKE
chmod +x "$WORK/bin/gh"

# Usage: answer <api path> <json>. What the fake gh returns for the path.
answer() {
    local path=$1 json=$2
    printf '%s' "$json" > "$API/$(printf '%s' "$path" | tr -c 'A-Za-z0-9\n' '_')"
}

git_q() {
    git -C "$REPO_DIR" -c user.name=test -c user.email=test@example.com "$@" > /dev/null 2>&1
}

git_q init -q -b feature
echo "let a = 1" > "$REPO_DIR/src/a.swift"
git_q add -A
git_q commit -q -m code
OLD=$(git -C "$REPO_DIR" rev-parse HEAD)
echo "# notes" > "$REPO_DIR/docs/notes.md"
git_q add -A
git_q commit -q -m docs
DOCS_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)
echo "let a = 2" > "$REPO_DIR/src/a.swift"
git_q add -A
git_q commit -q -m code2
CODE_HEAD=$(git -C "$REPO_DIR" rev-parse HEAD)

# Usage: job <name> <status> <conclusion or null>. One job of a run, as JSON.
job() {
    local name=$1 status=$2 result=$3 conclusion=null
    [[ "$result" = null ]] || conclusion="\"$result\""
    printf '{"name":"%s","status":"%s","conclusion":%s}' "$name" "$status" "$conclusion"
}

# Usage: check <case> <head commit> <head run state: running|finished|none> <expected: kept|listed> <job>...
# The superseded run 100 (commit OLD, pull request 7) waits; the head's run is 200 with the given jobs.
check() {
    local name=$1 head=$2 state=$3 expected=$4 jobs running finished out got
    shift 4
    jobs=$(IFS=,; printf '%s' "$*")
    rm -f "$API"/*
    running="{\"id\":100,\"event\":\"pull_request\",\"head_branch\":\"feature\",\"head_sha\":\"$OLD\",\"name\":\"iOS\"}"
    finished=""
    [[ "$state" = running ]] && running="$running,{\"id\":200,\"event\":\"pull_request\",\"head_branch\":\"feature\",\"head_sha\":\"$head\",\"name\":\"iOS\"}"
    [[ "$state" = finished ]] && finished="{\"id\":200,\"name\":\"iOS\",\"run_number\":2}"
    for status in queued waiting pending requested; do answer "repos/o/r/actions/runs?status=$status&per_page=100" '{"workflow_runs":[]}'; done
    answer "repos/o/r/actions/runs?status=in_progress&per_page=100" "{\"workflow_runs\":[$running]}"
    answer "repos/o/r/pulls?state=open&per_page=100" "[{\"number\":7,\"head\":{\"ref\":\"feature\",\"sha\":\"$head\"}}]"
    answer "repos/o/r/actions/runs?head_sha=$head&per_page=100" "{\"workflow_runs\":[$finished]}"
    answer "repos/o/r/actions/runs/200/jobs?per_page=100" "{\"jobs\":[$jobs]}"
    out=$(cd "$REPO_DIR" && CYL_FAKE_API="$API" PATH="$WORK/bin:$PATH" bash scripts/ci-stale-runs.sh --cancel o/r 2>&1)
    got=kept
    grep -q '/actions/runs/100/cancel' "$API/posts" 2> /dev/null && got=listed
    if [[ "$got" = "$expected" ]]; then
        PASS=$((PASS + 1)); echo "ok   $name: $got"
    else
        FAIL=$((FAIL + 1)); echo "FAIL $name: expected $expected, got $got"; printf '%s\n' "$out" | sed 's/^/     /'
    fi
}

# The name of the gated job in the fake runs.
MENU_TESTS="Unit tests (menu)"

command -v jq > /dev/null || { echo "error: jq is needed" >&2; exit 2; }

check "a documents-only head whose shellcheck job still waits keeps the run" "$DOCS_HEAD" running kept \
    "$(job Changes completed success)" "$(job shellcheck queued null)" "$(job "$MENU_TESTS" completed skipped)"
check "a documents-only head whose Changes job still runs keeps the run" "$DOCS_HEAD" running kept \
    "$(job Changes in_progress null)" "$(job shellcheck queued null)" "$(job "$MENU_TESTS" queued null)"
check "a documents-only head that did not skip (a gated job waits) lists the run" "$DOCS_HEAD" running listed \
    "$(job Changes completed success)" "$(job shellcheck completed success)" "$(job "$MENU_TESTS" queued null)"
check "a documents-only head that finished after running its jobs lists the run" "$DOCS_HEAD" finished listed \
    "$(job Changes completed success)" "$(job shellcheck completed success)" "$(job "$MENU_TESTS" completed success)"
check "a documents-only head that finished with its jobs skipped keeps the run" "$DOCS_HEAD" finished kept \
    "$(job Changes completed success)" "$(job shellcheck completed success)" "$(job "$MENU_TESTS" completed skipped)"
check "a documents-only head with no run yet keeps the run" "$DOCS_HEAD" none kept
check "a documents-only head whose merge conflict check passed keeps the run" "$DOCS_HEAD" finished kept \
    "$(job "Merge conflict check" completed success)" "$(job Changes completed success)" "$(job "$MENU_TESTS" completed skipped)"
check "a head that changes code lists the run" "$CODE_HEAD" running listed \
    "$(job Changes completed success)" "$(job shellcheck completed success)" "$(job "$MENU_TESTS" completed skipped)"

echo "$PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
