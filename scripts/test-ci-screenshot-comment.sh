#!/bin/sh
# Usage: sh scripts/test-ci-screenshot-comment.sh
# [EN] Runs scripts/ci-screenshot-comment.sh with a stand-in `gh` and a local bare repository as the image repository
#      (no network). [CN] 用假 gh 与本地裸仓库（代替图片仓库）运行截图脚本（不联网）。
set -eu
cd "$(dirname "$0")/.."
ROOT=$PWD
SCRIPT="$ROOT/scripts/ci-screenshot-comment.sh"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cvcm-comment.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
REAL_GIT=$(command -v git)
export REAL_GIT WORK
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t \
  GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GITHUB_REPOSITORY=o/r GITHUB_RUN_ID=5 GITHUB_SERVER_URL=https://github.com PR_NUMBER=7 HEAD_SHA=abc123
export GITHUB_OUTPUT="$WORK/output" FAKE_LOG="$WORK/gh.log"
ASSETS=CollectionViewClassifyMenu/docs/assets

mkdir "$WORK/bin"
cat > "$WORK/bin/gh" <<'GH'
#!/bin/sh
case "$*" in
  *"/pulls/7/files"*) printf '%s\n' "$FAKE_FILES" ;;
  *"--method PATCH"*) echo "PATCH $*" >> "$FAKE_LOG" ;;
  *"--method POST"*) echo "POST $*" >> "$FAKE_LOG" ;;
  *"/issues/7/comments"*) [ -z "$FAKE_IDS" ] || printf '%s\n' "$FAKE_IDS" ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
GH
chmod +x "$WORK/bin/gh"
PATH="$WORK/bin:$PATH"

fail() { echo "FAIL $1"; exit 1; }

# Usage: filter <name> <changed files> <expected needed>
filter() {
  : > "$GITHUB_OUTPUT"
  FAKE_FILES=$2 sh "$SCRIPT" needed > /dev/null
  [ "$(cat "$GITHUB_OUTPUT")" = "needed=$3" ] || fail "$1"
  echo "ok $1"
}
filter "library source" "CollectionViewClassifyMenu/Class/A.m" true
filter "example source" "Example-Swift/CYLTagEditorExample/A.swift" true
filter "the push script itself" "scripts/ci-screenshot-comment.sh" true
filter "the shrink script" "scripts/shrink-screenshots.py" true
filter "documents, tests, workflows" "Example/README.md
Example/CYLMenuExampleTests/A.swift
Example-Swift/CYLTagEditorExampleTests/A.swift
Example-Shared/TestSupport/A.swift
scripts/test-ci-screenshot-comment.sh
.github/workflows/ios.yml" false

# The stand-in image repository, with one unrelated image.
git init -q --bare "$WORK/images.git"
git -C "$WORK/images.git" symbolic-ref HEAD refs/heads/master
git -C "$WORK/images.git" config uploadpack.allowFilter true
git clone -q "$WORK/images.git" "$WORK/seed" 2> /dev/null
mkdir -p "$WORK/seed/$ASSETS"
echo keep > "$WORK/seed/$ASSETS/other.png"
git -C "$WORK/seed" add -A
git -C "$WORK/seed" commit -q -m seed
git -C "$WORK/seed" push -q origin HEAD:master
export IMAGE_REPO_URL="file://$WORK/images.git"

mkdir -p "$WORK/shots/screenshots"
echo one > "$WORK/shots/screenshots/a@en.png"
echo two > "$WORK/shots/screenshots/b.png"

count() { git -C "$WORK/images.git" rev-list --count master; }
show() { git -C "$WORK/images.git" show "master:$ASSETS/$1"; }
run_push() {
  : > "$GITHUB_OUTPUT"
  IMAGE_REPO_TOKEN=secret-value sh "$SCRIPT" push "$WORK/shots" > "$WORK/push.log" 2>&1
}

run_push || { cat "$WORK/push.log"; fail "first push"; }
[ "$(count)" = 2 ] && [ "$(show ci-pr-7-a@en.png)" = one ] && [ "$(show other.png)" = keep ] || fail "first push"
[ "$(cat "$GITHUB_OUTPUT")" = "sha=$(git -C "$WORK/images.git" rev-parse master)" ] || fail "sha output"
echo "ok first run adds one commit, keeps other files"

run_push || fail "unchanged"
[ "$(count)" = 2 ] || fail "unchanged"
grep -qF 'No image changed' "$WORK/push.log" || fail "unchanged message"
echo "ok unchanged images make no commit"

echo three > "$WORK/shots/screenshots/b.png"
run_push || fail "overwrite"
[ "$(count)" = 3 ] && [ "$(show ci-pr-7-b.png)" = three ] || fail "overwrite"
echo "ok a later run overwrites in one commit"

# Another run pushes first: a fake git commits to the remote just before the first push.
mkdir "$WORK/race"
cat > "$WORK/race/git" <<'GIT'
#!/bin/sh
case " $* " in
  *" push -q origin HEAD:master "*)
    if [ ! -e "$WORK/raced" ]; then
      : > "$WORK/raced"
      "$REAL_GIT" -C "$WORK/seed" pull -q origin master
      "$REAL_GIT" -C "$WORK/seed" commit -q --allow-empty -m other
      "$REAL_GIT" -C "$WORK/seed" push -q origin HEAD:master
    fi ;;
esac
exec "$REAL_GIT" "$@"
GIT
chmod +x "$WORK/race/git"
echo four > "$WORK/shots/screenshots/b.png"
(PATH="$WORK/race:$PATH"; run_push) || { cat "$WORK/push.log"; fail "race"; }
[ -e "$WORK/raced" ] && [ "$(count)" = 5 ] && [ "$(show ci-pr-7-b.png)" = four ] || fail "race"
echo "ok a lost race is retried without force"

printf '#!/bin/sh\necho try >> "%s/tries"\nexit 1\n' "$WORK" > "$WORK/images.git/hooks/pre-receive"
chmod +x "$WORK/images.git/hooks/pre-receive"
echo five > "$WORK/shots/screenshots/b.png"
if run_push; then fail "refusal"; fi
grep -qF 'refused the push' "$WORK/push.log" && [ "$(wc -l < "$WORK/tries" | tr -d ' ')" = 1 ] && [ "$(count)" = 5 ] \
  || fail "refusal"
echo "ok a refused push stops after one try"

if grep -qF secret-value "$WORK/push.log" "$GITHUB_OUTPUT"; then fail "token in output"; fi
if IMAGE_REPO_TOKEN='' sh "$SCRIPT" push "$WORK/shots" > /dev/null 2>&1; then fail "empty token"; fi
echo "ok the token is not printed; an empty one stops"

: > "$FAKE_LOG"
FAKE_IDS="" sh "$SCRIPT" comment "$WORK/shots" f00d > /dev/null
grep -q '^POST ' "$FAKE_LOG" || fail "create"
grep -qF '<!-- cvcm-example-screenshots -->' "$FAKE_LOG" || fail "marker"
grep -qF "https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/$ASSETS/ci-pr-7-a@en.png" "$FAKE_LOG" || fail "url"
grep -qF 'not pinned' "$FAKE_LOG" || fail "footer"
: > "$FAKE_LOG"
FAKE_IDS="11
12" sh "$SCRIPT" comment "$WORK/shots" f00d > /dev/null
[ "$(grep -c '^PATCH ' "$FAKE_LOG")" = 1 ] || fail "update"
grep -qF 'issues/comments/11 ' "$FAKE_LOG" || fail "update id"
echo "ok one marked comment is created, then updated"
