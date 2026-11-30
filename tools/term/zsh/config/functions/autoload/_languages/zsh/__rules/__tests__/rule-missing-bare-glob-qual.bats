bats_load_library 'helper'
bats_load_library 'rules-helper'

# Fixture lives at the autoload subpath within the mocked OROSHI_ROOT
run_this_rule() {
  bats_tmp_dir
  bats_mock_env "OROSHI_ROOT" "$BATS_TMP_DIR"
  mkdir -p "$BATS_TMP_DIR/tools/term/zsh/config/functions/autoload"
  run_rule "${BATS_TEST_DIRNAME}/../rule-missing-bare-glob-qual.zsh" "zshLintRule_missingBareGlobQual" "tools/term/zsh/config/functions/autoload/test" "$@"
}

@test "flags autoloaded function using (N) without bare_glob_qual" {
  local -a input=( '# My function' 'local files=(~/dir/*(N))' )
  run_this_rule "${input[@]}"
  expect_rule_violation missingBareGlobQual 1
}

@test "flags autoloaded function using (N.on) without bare_glob_qual" {
  local -a input=( '# My function' 'for file in ~/dir/*(N.on); do echo "$file"; done' )
  run_this_rule "${input[@]}"
  expect_rule_violation missingBareGlobQual 1
}

@test "clean — setopt local_options bare_glob_qual present" {
  local -a input=( '# My function' 'setopt local_options bare_glob_qual' 'local files=(~/dir/*(N))' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "clean — qualifier only in a comment" {
  local -a input=( '# Lists files with *(N) qualifier' 'echo hello' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "flags — bare_glob_qual only in a comment does not count" {
  local -a input=( '# setopt local_options bare_glob_qual' 'local files=(~/dir/*(N))' )
  run_this_rule "${input[@]}"
  expect_rule_violation missingBareGlobQual 1
}

@test "clean — has shebang (script, not an autoloaded function)" {
  local -a input=( '#!/usr/bin/env zsh' 'local files=(~/dir/*(N))' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "flags — sourced .zsh file inside autoload (__lib)" {
  local -a input=( '# My lib' 'for file in ~/dir/*/status.txt(N); do echo "$file"; done' )
  bats_tmp_dir
  bats_mock_env "OROSHI_ROOT" "$BATS_TMP_DIR"
  mkdir -p "$BATS_TMP_DIR/tools/term/zsh/config/functions/autoload/ai/__lib"
  run_rule "${BATS_TEST_DIRNAME}/../rule-missing-bare-glob-qual.zsh" "zshLintRule_missingBareGlobQual" "tools/term/zsh/config/functions/autoload/ai/__lib/lib.zsh" "${input[@]}"
  expect_rule_violation missingBareGlobQual 1
}

@test "flags — .zsh file outside autoload" {
  local -a input=( '# My segment' 'local files=(~/dir/*(N))' )
  bats_tmp_dir
  bats_mock_env "OROSHI_ROOT" "$BATS_TMP_DIR"
  run_rule "${BATS_TEST_DIRNAME}/../rule-missing-bare-glob-qual.zsh" "zshLintRule_missingBareGlobQual" "test.zsh" "${input[@]}"
  expect_rule_violation missingBareGlobQual 1
}

@test "clean — no glob qualifier" {
  local -a input=( '# My function' 'local files=(~/dir/*)' 'echo "(N)"' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "message names the setopt line to add" {
  local -a input=( '# My function' 'local files=(~/dir/*(N))' )
  run_this_rule "${input[@]}"
  [[ "$output" == *"setopt local_options bare_glob_qual"* ]]
}
