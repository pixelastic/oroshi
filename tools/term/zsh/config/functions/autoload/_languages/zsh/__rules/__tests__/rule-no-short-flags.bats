bats_load_library 'helper'
bats_load_library 'rules-helper'

run_this_rule() {
  run_rule "${BATS_TEST_DIRNAME}/../rule-no-short-flags.zsh" "zshLintRule_noShortFlags" "test.zsh" "$@"
}

@test "flags a short flag on an external command" {
  run_this_rule 'ls -l'
  expect_rule_violation noShortFlags 1
}

@test "flags a short flag on a builtin" {
  run_this_rule 'print -r foo'
  expect_rule_violation noShortFlags 1
}

@test "reports the command and the flag letter in the message" {
  run_this_rule 'ls -l'
  [[ "$output" == *"ls"*"-l"* ]]
}

@test "clean when the command:-x pair is in the allowlist" {
  run_this_rule 'local -a items'
  expect_clean
}

@test "still flags another flag of an allowlisted command" {
  run_this_rule 'local -U items'
  expect_rule_violation noShortFlags 1
}

@test "clean for long flags" {
  run_this_rule 'ls --long'
  expect_clean
}

@test "clean for comment lines" {
  run_this_rule '# ls -l'
  expect_clean
}

@test "flags a short flag after a pipe" {
  run_this_rule 'echo foo | sort -u'
  [[ "$output" == *"sort"*"-u"* ]]
}

@test "clean for test flags inside [[ ]]" {
  run_this_rule '[[ -f "$file" ]] && return'
  expect_clean
}

@test "clean for flags inside quoted strings" {
  run_this_rule "echo 'ls -l'"
  expect_clean
}

@test "line number is correct" {
  run_this_rule '' 'ls -l'
  expect_rule_violation noShortFlags 2
}
