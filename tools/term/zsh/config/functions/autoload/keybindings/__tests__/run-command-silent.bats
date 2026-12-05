bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fake zle: records each widget call, so tests can check what the helper asks zle to do
  zle() {
    echo "$*" >>"$BATS_TMP_DIR/zle-calls"
    echo "zle $*" >>"$BATS_TMP_DIR/order"
  }

  # Fake prompt refresh: records its order relative to zle
  oroshi-prompt-refresh() { echo "refresh" >>"$BATS_TMP_DIR/order"; }

  # Fake command: records its arguments
  fake-command() { echo "$*" >"$BATS_TMP_DIR/command-calls"; }

  bats_mock zle fake-command oroshi-prompt-refresh
}

@test "runs the command with its arguments" {
  bats_run_zsh "run-command-silent fake-command --flag value"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/command-calls")" = "--flag value" ]]
}

@test "redraws the prompt after the command" {
  bats_run_zsh "run-command-silent fake-command"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/zle-calls")" = "reset-prompt" ]]
}

@test "leaves the command line untouched" {
  bats_run_zsh "BUFFER='git sta'; run-command-silent fake-command; echo \$BUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = *"git sta" ]]
}

@test "does not submit a line, so history stays clean" {
  bats_run_zsh "run-command-silent fake-command"
  [[ "$(cat "$BATS_TMP_DIR/zle-calls")" != *"accept-line"* ]]
  [[ "$(cat "$BATS_TMP_DIR/zle-calls")" != *"push-input"* ]]
}

@test "fails without a command" {
  bats_run_zsh "run-command-silent"
  [[ "$status" -ne 0 ]]
  [[ ! -f "$BATS_TMP_DIR/zle-calls" ]]
}

@test "redraws the prompt even when the command fails" {
  failing-command() { return 1; }
  bats_mock failing-command

  bats_run_zsh "run-command-silent failing-command"
  [[ "$(cat "$BATS_TMP_DIR/zle-calls")" = "reset-prompt" ]]
}

@test "refreshes the prompt data before redrawing the prompt" {
  bats_run_zsh "run-command-silent fake-command"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/order")" = $'refresh\nzle reset-prompt' ]]
}

@test "redraws the prompt even when the prompt refresh fails" {
  oroshi-prompt-refresh() { return 1; }
  bats_mock oroshi-prompt-refresh

  bats_run_zsh "run-command-silent fake-command"
  [[ "$(cat "$BATS_TMP_DIR/zle-calls")" = "reset-prompt" ]]
}

# First argument is a help flag
@test "prints the documentation with --help as first argument" {
  bats_run_zsh "run-command-silent --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Run a command from a keybinding, without touching the command line or the history"* ]]
  [[ "$output" == *"Usage"* ]]
}

@test "prints the documentation with -h as first argument" {
  bats_run_zsh "run-command-silent -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Run a command from a keybinding, without touching the command line or the history"* ]]
  [[ "$output" == *"Usage"* ]]
}

@test "does not run any command when the first argument is a help flag" {
  bats_run_zsh "run-command-silent --help fake-command"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/command-calls" ]]
  [[ ! -e "$BATS_TMP_DIR/zle-calls" ]]
}

# Help flag comes later
@test "forwards --help to the command when it is not the first argument" {
  bats_run_zsh "run-command-silent fake-command --help"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/command-calls")" = "--help" ]]
}

@test "forwards -h to the command when it is not the first argument" {
  bats_run_zsh "run-command-silent fake-command -h"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/command-calls")" = "-h" ]]
}
