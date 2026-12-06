bats_load_library 'helper'
bats_load_library 'rules-helper'

run_this_rule() {
  bats_tmp_dir
  mkdir -p "$BATS_TMP_DIR/tools/term/zsh/config/functions/autoload"
  run_rule "${BATS_TEST_DIRNAME}/../rule-missing-help-handler.zsh" "zshLintRule_missingHelpHandler" "tools/term/zsh/config/functions/autoload/test" "$@"
}

@test "flags function without the help handler" {
  local -a input=( '# My function' 'setopt local_options err_return' 'echo hello' )
  run_this_rule "${input[@]}"
  expect_rule_violation missingHelpHandler 1
}

@test "clean — skips scripts with a shebang" {
  local -a input=( '#!/usr/bin/env zsh' '# My script' 'set -e' 'echo hello' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "flags help handler that only appears in a comment" {
  local -a input=( '# source helper-help-handler || return 0' 'echo hello' )
  run_this_rule "${input[@]}"
  expect_rule_violation missingHelpHandler 1
}

@test "clean — function sources the help handler" {
  local -a input=( '# My function' 'source helper-help-handler || return 0' 'setopt local_options err_return' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "clean — script sources the help handler" {
  local -a input=( '#!/usr/bin/env zsh' '# My script' 'source helper-help-handler || return 0' 'set -e' )
  run_this_rule "${input[@]}"
  expect_clean
}

@test "clean — skips files in any folder starting with __" {
  bats_tmp_dir
  mkdir -p "$BATS_TMP_DIR/tools/term/zsh/config/functions/autoload/__anything"
  run_rule "${BATS_TEST_DIRNAME}/../rule-missing-help-handler.zsh" "zshLintRule_missingHelpHandler" "tools/term/zsh/config/functions/autoload/__anything/helper" \
    'echo no handler here'
  expect_clean
}

@test "clean — skips files outside the autoload dir (e.g. compdef)" {
  bats_tmp_dir
  mkdir -p "$BATS_TMP_DIR/tools/term/zsh/config/completion/compdef"
  run_rule "${BATS_TEST_DIRNAME}/../rule-missing-help-handler.zsh" "zshLintRule_missingHelpHandler" "tools/term/zsh/config/completion/compdef/_foo" \
    '#compdef' 'echo no handler here'
  expect_clean
}
