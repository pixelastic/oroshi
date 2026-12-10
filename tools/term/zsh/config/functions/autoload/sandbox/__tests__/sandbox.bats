bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_ROOT "$BATS_TMP_DIR/oroshi"
  bats_mock_env OROSHI_MAIN_ROOT "$BATS_TMP_DIR/main"
  bats_mock_env XDG_STATE_HOME "$BATS_TMP_DIR/state"

  # Fake nono that logs its args, then runs the command after the `--`
  nono() {
    echo "nono $*" >> "$BATS_TMP_DIR/nono-calls.txt"
    while [[ "$1" != "--" ]]; do shift; done
    shift
    "$@"
  }
  bats_mock nono
}

@test "runs the command inside nono with the oroshi profile" {
  bats_run_zsh "cd $BATS_TMP_DIR && sandbox echo hello"

  local profile="$BATS_TMP_DIR/main/private/config/ai/nono/oroshi.json"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "hello" ]]
  [[ "$(cat "$BATS_TMP_DIR/nono-calls.txt")" == "nono run --allow-cwd --profile $profile -- echo hello" ]]
}

@test "grants nono write access to the git folder of the current repo" {
  mkdir -p "$BATS_TMP_DIR/repo"
  git init --quiet "$BATS_TMP_DIR/repo"

  bats_run_zsh "cd $BATS_TMP_DIR/repo && sandbox echo hello"

  local profile="$BATS_TMP_DIR/main/private/config/ai/nono/oroshi.json"
  [[ "$(cat "$BATS_TMP_DIR/nono-calls.txt")" == "nono run --allow-cwd --allow $BATS_TMP_DIR/repo/.git --profile $profile -- echo hello" ]]
}

@test "runs the command with umask 022" {
  bats_run_zsh "umask 077 && sandbox zsh -c umask"

  [[ "$output" == "022" ]]
}

@test "returns the status of the command" {
  bats_run_zsh "sandbox zsh -c 'exit 3'"

  [[ "$status" -eq 3 ]]
}

@test "fails when no command is given" {
  bats_run_zsh "sandbox"

  [[ "$status" -eq 1 ]]
  [[ "$output" == *"needs a command"* ]]
}
