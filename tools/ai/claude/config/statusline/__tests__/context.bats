bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/context.zsh"
  export KITTY_CALLS="$BATS_TMP_DIR/kitty-calls.txt"

  context-badge() {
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
  bats_run_zsh "source '$SEGMENT'; getContextSegment '${1:-/other/dir}' '$2'; print -r -- \$REPLY"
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

@test "passes --sudo to the badge when OROSHI_CLAUDE_SUDO is 1" {
  context-badge() { echo "ARGS[${*:2}]"; }
  bats_mock context-badge

  bats_run_zsh "export OROSHI_CLAUDE_SUDO=1; source '$SEGMENT'; getContextSegment /some/dir ''; print -r -- \$REPLY"

  [[ "$status" -eq 0 ]]
  [[ "$output" == "ARGS[--sudo]" ]]
}

@test "does not pass --sudo to the badge when OROSHI_CLAUDE_SUDO is 0" {
  context-badge() { echo "ARGS[${*:2}]"; }
  bats_mock context-badge

  bats_run_zsh "export OROSHI_CLAUDE_SUDO=0; source '$SEGMENT'; getContextSegment /some/dir ''; print -r -- \$REPLY"

  [[ "$status" -eq 0 ]]
  [[ "$output" == "ARGS[]" ]]
}
