bats_load_library 'helper'

@test "calls autoloaded function and returns its output" {
  bats_run_zsh "bin-zsh echo hello"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "hello" ]]
}

@test "forwards multiple arguments" {
  bats_run_zsh "bin-zsh echo hello world"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "hello world" ]]
}

@test "propagates non-zero exit code" {
  bats_run_zsh "bin-zsh false"
  [[ "$status" -ne 0 ]]
}

@test "forwards --flag arguments" {
  bats_run_zsh "bin-zsh echo --verbose --dry-run"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "--verbose --dry-run" ]]
}

@test "forwards piped stdin" {
  bats_run_zsh "echo 'piped content' | bin-zsh cat"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "piped content" ]]
}

@test "fails with usage message when called without arguments" {
  bats_run_zsh "bin-zsh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "--alias resolves alias to underlying function" {
  bats_run_zsh "CLAUDECODE=0 bin-zsh --alias ls --help"
  [[ "$status" -eq 0 ]]
  # ls is aliased to better-ls (wraps exa), not system ls
  [[ "$output" == *"exa"* ]]
}

@test "--alias still runs autoloaded functions" {
  bats_run_zsh "CLAUDECODE=0 bin-zsh --alias echo hello"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "hello" ]]
}

@test "without --alias does not resolve aliases" {
  bats_run_zsh "bin-zsh ls --help"
  [[ "$status" -eq 0 ]]
  # Without --alias, ls is the system ls, not better-ls
  [[ "$output" != *"better-ls"* ]]
}

# First argument is a help flag
@test "prints the documentation with --help as first argument" {
  bats_run_zsh "bin-zsh --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Call any autoloaded ZSH function from non-ZSH contexts"* ]]
  [[ "$output" == *"Usage:"* ]]
}

@test "prints the documentation with -h as first argument" {
  bats_run_zsh "bin-zsh -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Call any autoloaded ZSH function from non-ZSH contexts"* ]]
  [[ "$output" == *"Usage:"* ]]
}

@test "does not run any command when the first argument is a help flag" {
  bats_tmp_dir
  bats_run_zsh "bin-zsh --help touch '$BATS_TMP_DIR/marker'"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/marker" ]]
}

# Help flag comes later
@test "forwards --help to the command when it is not the first argument" {
  bats_run_zsh "bin-zsh echo --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "--help" ]]
}

@test "forwards -h to the command when it is not the first argument" {
  bats_run_zsh "bin-zsh echo -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "-h" ]]
}
