bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Fixture helper: documented, sources the handler first, then prints a marker
  printf '#autoload\n# Fixture title\n#\n# Usage:\n# $ fixture-help arg\nsource helper-help-handler || return 0\necho BODY "$@"\n' > "$BATS_TMP_DIR/fixture-help"
  # Fixture helper without header comment
  printf 'source helper-help-handler || return 0\necho BODY\n' > "$BATS_TMP_DIR/fixture-bare"
  # The handler lives in scripts/bin, which must be in PATH for source to find it
  RUN_PREFIX="PATH=$BATS_TEST_DIRNAME/..:\$PATH; fpath=($BATS_TMP_DIR \$fpath); autoload -Uz fixture-help fixture-bare;"
}

# Flag present
@test "prints the documentation with --help as only argument" {
  bats_run_zsh "$RUN_PREFIX fixture-help --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'Fixture title\n\nUsage:\n$ fixture-help arg' ]]
}

@test "prints the documentation with -h as only argument" {
  bats_run_zsh "$RUN_PREFIX fixture-help -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'Fixture title\n\nUsage:\n$ fixture-help arg' ]]
}

@test "prints the documentation when --help is the last argument" {
  bats_run_zsh "$RUN_PREFIX fixture-help one two --help"
  [[ "$output" == $'Fixture title\n\nUsage:\n$ fixture-help arg' ]]
}

@test "prints the documentation when --help is between other arguments" {
  bats_run_zsh "$RUN_PREFIX fixture-help one --help two"
  [[ "$output" == $'Fixture title\n\nUsage:\n$ fixture-help arg' ]]
}

@test "prints exactly the output of helper-documentation for the helper" {
  bats_run_zsh "$RUN_PREFIX [[ \"\$(fixture-help --help)\" == \"\$(helper-documentation fixture-help)\" ]]"
  [[ "$status" -eq 0 ]]
}

@test "does not run the helper body" {
  bats_run_zsh "$RUN_PREFIX fixture-help --help"
  [[ "$output" != *BODY* ]]
}

@test "exits with code 0 once the helper stops" {
  bats_run_zsh "$RUN_PREFIX fixture-help --help >/dev/null; exit \$?"
  [[ "$status" -eq 0 ]]
}

@test "leaves the calling shell open" {
  bats_run_zsh "$RUN_PREFIX fixture-help --help >/dev/null; echo still-open"
  [[ "$output" == "still-open" ]]
}

# Flag absent
@test "runs the helper body without arguments" {
  bats_run_zsh "$RUN_PREFIX fixture-help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BODY" ]]
}

@test "runs the helper body with ordinary arguments" {
  bats_run_zsh "$RUN_PREFIX fixture-help one two"
  [[ "$output" == "BODY one two" ]]
}

@test "ignores -help" {
  bats_run_zsh "$RUN_PREFIX fixture-help -help"
  [[ "$output" == "BODY -help" ]]
}

@test "ignores flags that only contain help, like --helpful" {
  bats_run_zsh "$RUN_PREFIX fixture-help --helpful"
  [[ "$output" == "BODY --helpful" ]]
}

# No header
@test "prints nothing for a helper without header comment" {
  bats_run_zsh "$RUN_PREFIX fixture-bare --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

# Script caller
@test "prints the documentation when a script sources it" {
  mkdir -p "$BATS_TMP_DIR/bin"
  printf '#!/usr/bin/env zsh\n# Fixture script title\n# Usage:\n# $ fixture-script arg\nsource helper-help-handler || return 0\necho BODY\n' > "$BATS_TMP_DIR/bin/fixture-script"
  chmod +x "$BATS_TMP_DIR/bin/fixture-script"
  bats_run_zsh "PATH=$BATS_TEST_DIRNAME/..:$BATS_TMP_DIR/bin:\$PATH; fixture-script --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'Fixture script title\nUsage:\n$ fixture-script arg' ]]
}
