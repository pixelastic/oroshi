bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/ai/tangent/__lib/tangentFindDirectory.zsh'"
  STATE_DIR="$BATS_TMP_DIR/state/tangent"
}

# Create a tangent folder with the session marker of the given id: <main> <slug> <tangent-session>
make_tangent() {
  mkdir -p "$STATE_DIR/$1/$2"
  touch "$STATE_DIR/$1/$2/session-$3"
}

@test "prints the folder whose session marker matches the session id" {
  make_tangent main-1 first tangent-a
  make_tangent main-1 second tangent-b

  bats_run_zsh "${sourcePrefix}; tangentFindDirectory tangent-b"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$STATE_DIR/main-1/second" ]]
}

@test "finds the folder under any main session" {
  make_tangent main-1 first tangent-a
  make_tangent main-2 second tangent-b

  bats_run_zsh "${sourcePrefix}; tangentFindDirectory tangent-b"
  [[ "$output" == "$STATE_DIR/main-2/second" ]]
}

@test "fails when no folder matches" {
  make_tangent main-1 first tangent-a

  bats_run_zsh "${sourcePrefix}; tangentFindDirectory tangent-z"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}

@test "fails without a session id" {
  make_tangent main-1 first tangent-a

  bats_run_zsh "${sourcePrefix}; tangentFindDirectory ''"
  [[ "$status" -ne 0 ]]
}

@test "ignores a folder without a session marker" {
  mkdir -p "$STATE_DIR/main-1/first"

  bats_run_zsh "${sourcePrefix}; tangentFindDirectory tangent-a"
  [[ "$status" -ne 0 ]]
}

@test "ignores a folder with only a legacy session.txt" {
  mkdir -p "$STATE_DIR/main-1/first"
  echo "tangent-a" >"$STATE_DIR/main-1/first/session.txt"

  bats_run_zsh "${sourcePrefix}; tangentFindDirectory tangent-a"
  [[ "$status" -ne 0 ]]
}
