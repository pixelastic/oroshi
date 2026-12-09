bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export OROSHI_SANDBOX=1
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"
  bats_disable_worktree_aware

  # Counting git shim, put first in PATH by context_segment: a badge render that needs git calls it
  mkdir -p "$BATS_TMP_DIR/bin"
  export GIT_CALLS="$BATS_TMP_DIR/git-calls.txt"
  printf '#!/bin/sh\necho called >>"$GIT_CALLS"\n' >"$BATS_TMP_DIR/bin/git"
  chmod +x "$BATS_TMP_DIR/bin/git"

  CACHE_FILE="$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline/context-badge.json"
  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/context.zsh"
  export KITTY_CALLS="$BATS_TMP_DIR/kitty-calls.txt"

  context-badge() {
    command git status >/dev/null 2>&1
    [[ "$1" != "/some/dir" ]] && return 0
    case "$2" in
      --tangent) echo "BADGE[$3]" ;;
      --worker) echo "WORKER[$3]" ;;
      *) echo "BADGE" ;;
    esac
  }
  kitty-tab-title() {
    echo called >>"$KITTY_CALLS"
    echo "my-tab"
  }
  bats_mock context-badge kitty-tab-title
}

# Mark the session as a tangent session
# Usage: make_marker <sessionId>
make_marker() {
  mkdir -p "$BATS_TMP_DIR/state/tangent/main-1/some-slug"
  touch "$BATS_TMP_DIR/state/tangent/main-1/some-slug/session-$1"
}

# Mark the session as a worker session
# Usage: make_worker_marker <sessionId>
make_worker_marker() {
  mkdir -p "$BATS_TMP_DIR/state/worker/main-1/some-slug"
  touch "$BATS_TMP_DIR/state/worker/main-1/some-slug/session-$1"
}

# Source the segment, call it with the given directory and session id and print the REPLY
# Usage: context_segment [currentDir] [sessionId]
context_segment() {
  bats_run_zsh "export PATH='$BATS_TMP_DIR/bin':\$PATH; source '$SEGMENT'; getContextSegment '${1:-/other/dir}' '$2'; print -r -- \$REPLY"
}

# Source the segment, call the guard with the given session id
# Usage: session_is_tangent <sessionId>
session_is_tangent() {
  bats_run_zsh "source '$SEGMENT'; sessionIsTangent '$1'"
}

@test "writes the context badge when the directory belongs to a project" {
  context_segment /some/dir
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE" ]]
}

@test "writes nothing when the directory has no badge" {
  context_segment /other/dir
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "writes the tangent badge with the slug when the session has a marker" {
  make_marker abc-123
  context_segment /some/dir abc-123
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE[some-slug]" ]]
  [[ ! -e "$KITTY_CALLS" ]]
}

@test "writes the plain badge when the session has no marker" {
  make_marker other-session
  context_segment /some/dir abc-123
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE" ]]
}

@test "does not call kitty when the session has no marker" {
  make_marker other-session
  context_segment /some/dir abc-123
  [[ ! -e "$KITTY_CALLS" ]]
}

@test "writes the plain badge when the session id is empty" {
  make_marker abc-123
  context_segment /some/dir ""
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE" ]]
  [[ ! -e "$KITTY_CALLS" ]]
}

@test "sessionIsTangent succeeds when the session has a marker" {
  make_marker abc-123
  session_is_tangent abc-123
  [[ "$status" -eq 0 ]]
}

@test "sessionIsTangent fails when the session has no marker" {
  make_marker other-session
  session_is_tangent abc-123
  [[ "$status" -eq 1 ]]
}

@test "sessionIsTangent fails when the session id is empty" {
  make_marker abc-123
  session_is_tangent ""
  [[ "$status" -eq 1 ]]
}

@test "writes the worker badge with the slug when the session has a worker marker" {
  make_worker_marker abc-123
  context_segment /some/dir abc-123
  [[ "$status" -eq 0 ]]
  [[ "$output" == "WORKER[some-slug]" ]]
  [[ ! -e "$KITTY_CALLS" ]]
}

@test "writes the plain badge when the session has only another worker marker" {
  make_worker_marker other-session
  context_segment /some/dir abc-123
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE" ]]
  [[ ! -e "$KITTY_CALLS" ]]
}

@test "passes --sudo to the badge outside the sandbox" {
  context-badge() { echo "ARGS[${*:2}]"; }
  bats_mock context-badge

  bats_run_zsh "unset OROSHI_SANDBOX; source '$SEGMENT'; getContextSegment /some/dir ''; print -r -- \$REPLY"

  [[ "$status" -eq 0 ]]
  [[ "$output" == "ARGS[--sudo]" ]]
}

@test "does not pass --sudo to the badge inside the sandbox" {
  context-badge() { echo "ARGS[${*:2}]"; }
  bats_mock context-badge

  bats_run_zsh "export OROSHI_SANDBOX=1; source '$SEGMENT'; getContextSegment /some/dir ''; print -r -- \$REPLY"

  [[ "$status" -eq 0 ]]
  [[ "$output" == "ARGS[]" ]]
}

# Count the git calls the badge render made
# Usage: git_call_count
git_call_count() {
  [[ -f "$GIT_CALLS" ]] && wc --lines <"$GIT_CALLS" | tr --delete ' ' || echo 0
}

@test "saves the badge and the directory in the context badge cache" {
  context_segment /some/dir abc-123
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.cwd' "$CACHE_FILE")" == "/some/dir" ]]
  [[ "$(jq --raw-output '.badge' "$CACHE_FILE")" == "BADGE" ]]
}

@test "returns the cached badge without calling git when the directory is unchanged" {
  context_segment /some/dir abc-123
  [[ "$(git_call_count)" -eq 1 ]]
  rm "$GIT_CALLS"

  context_segment /some/dir abc-123
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE" ]]
  [[ "$(git_call_count)" -eq 0 ]]
}

@test "recomputes the badge and rewrites the cache when the directory changes" {
  mkdir -p "$(dirname "$CACHE_FILE")"
  jo cwd=/old/dir mode=sandbox badge=STALE >"$CACHE_FILE"

  context_segment /some/dir abc-123
  [[ "$output" == "BADGE" ]]
  [[ "$(git_call_count)" -eq 1 ]]
  [[ "$(jq --raw-output '.cwd' "$CACHE_FILE")" == "/some/dir" ]]
  [[ "$(jq --raw-output '.badge' "$CACHE_FILE")" == "BADGE" ]]
}

@test "recomputes the badge and rewrites the cache when the cache file is invalid" {
  mkdir -p "$(dirname "$CACHE_FILE")"
  echo "not json" >"$CACHE_FILE"

  context_segment /some/dir abc-123
  [[ "$output" == "BADGE" ]]
  [[ "$(git_call_count)" -eq 1 ]]
  [[ "$(jq --raw-output '.badge' "$CACHE_FILE")" == "BADGE" ]]
}

@test "writes no cache file without a session id" {
  context_segment /some/dir ""
  [[ "$output" == "BADGE" ]]
  [[ ! -e "$BATS_TMP_DIR/cache" ]]

  context_segment /some/dir ""
  [[ "$(git_call_count)" -eq 2 ]]
}

@test "caches the tangent badge of a tangent session" {
  make_marker abc-123
  context_segment /some/dir abc-123
  [[ "$output" == "BADGE[some-slug]" ]]
  rm "$GIT_CALLS"

  context_segment /some/dir abc-123
  [[ "$output" == "BADGE[some-slug]" ]]
  [[ "$(git_call_count)" -eq 0 ]]
}

@test "caches the worker badge of a worker session" {
  make_worker_marker abc-123
  context_segment /some/dir abc-123
  [[ "$output" == "WORKER[some-slug]" ]]
  rm "$GIT_CALLS"

  context_segment /some/dir abc-123
  [[ "$output" == "WORKER[some-slug]" ]]
  [[ "$(git_call_count)" -eq 0 ]]
}

@test "saves the mode in the context badge cache" {
  context_segment /some/dir abc-123
  [[ "$(jq --raw-output '.mode' "$CACHE_FILE")" == "sandbox" ]]
}

@test "recomputes the badge when the session leaves the sandbox" {
  context_segment /some/dir abc-123
  rm "$GIT_CALLS"

  OROSHI_SANDBOX="" context_segment /some/dir abc-123
  [[ "$(git_call_count)" -eq 1 ]]
  [[ "$(jq --raw-output '.mode' "$CACHE_FILE")" == "sudo" ]]
}

@test "recomputes the badge when the session becomes a tangent session" {
  context_segment /some/dir abc-123
  rm "$GIT_CALLS"

  make_marker abc-123
  context_segment /some/dir abc-123
  [[ "$output" == "BADGE[some-slug]" ]]
  [[ "$(git_call_count)" -eq 1 ]]
  [[ "$(jq --raw-output '.mode' "$CACHE_FILE")" == "sandbox tangent:some-slug" ]]
}

@test "recomputes the badge when the session becomes a worker session" {
  context_segment /some/dir abc-123
  rm "$GIT_CALLS"

  make_worker_marker abc-123
  context_segment /some/dir abc-123
  [[ "$output" == "WORKER[some-slug]" ]]
  [[ "$(git_call_count)" -eq 1 ]]
  [[ "$(jq --raw-output '.mode' "$CACHE_FILE")" == "sandbox worker:some-slug" ]]
}
