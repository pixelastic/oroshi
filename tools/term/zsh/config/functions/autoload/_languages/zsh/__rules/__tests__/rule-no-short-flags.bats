bats_load_library 'helper'
bats_load_library 'rules-helper'

run_this_rule() {
  run_rule "${BATS_TEST_DIRNAME}/../rule-no-short-flags.zsh" "zshLintRule_noShortFlags" "test.zsh" "$@"
}

@test "flags a short flag on an external command" {
  use_allowlist '# empty'
  run_this_rule 'ls -l'
  expect_rule_violation noShortFlags 1
}

@test "flags a short flag on a builtin" {
  use_allowlist '# empty'
  run_this_rule 'print -r foo'
  expect_rule_violation noShortFlags 1
}

@test "reports the command and the flag letter in the message" {
  use_allowlist '# empty'
  run_this_rule 'ls -l'
  [[ "$output" == *"ls"*"-l"* ]]
}

@test "clean when the command:-x pair is in the allowlist" {
  use_allowlist 'local:-a'
  run_this_rule 'local -a items'
  expect_clean
}

@test "still flags another flag of an allowlisted command" {
  use_allowlist 'local:-a'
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

@test "clean for flags inside a trailing comment" {
  use_allowlist '# empty'
  run_this_rule 'SC2157  # argument to implicit -n always true'
  expect_clean
}

@test "flags a short flag before a trailing comment" {
  use_allowlist '# empty'
  run_this_rule 'ls -l  # list files'
  expect_rule_violation noShortFlags 1
}

@test "clean for flags inside quoted strings" {
  run_this_rule "echo 'ls -l'"
  expect_clean
}

# Replace the allowlist with the given lines for the next run_this_rule call
use_allowlist() {
  bats_tmp_dir
  printf '%s\n' "$@" > "$BATS_TMP_DIR/allowlist.txt"
  echo "_zshLintShortFlagsAllowlist='$BATS_TMP_DIR/allowlist.txt'" > "$BATS_TMP_DIR/mock.zsh"
}

@test "flags each letter of a grouped flag" {
  use_allowlist '# empty'
  run_this_rule 'rm -rf dir'
  [[ "$output" == *"rm"*"-r"* ]]
  [[ "$output" == *"rm"*"-f"* ]]
}

@test "flags only the letters missing from the allowlist" {
  use_allowlist 'rm:-r'
  run_this_rule 'rm -rf dir'
  [[ "$output" == *"rm"*"-f"* ]]
  [[ "$output" != *"-r"* ]]
}

@test "clean when every letter of a grouped flag is allowed" {
  use_allowlist 'rm:-r' 'rm:-f'
  run_this_rule 'rm -rf dir'
  expect_clean
}

@test "clean when the whole command is in the allowlist" {
  use_allowlist 'rm'
  run_this_rule 'rm -rf dir'
  expect_clean
}

@test "whole command entry does not permit other commands" {
  use_allowlist 'rm'
  run_this_rule 'ls -l'
  expect_rule_violation noShortFlags 1
}

@test "checks a flag with an attached value on its leading letter" {
  use_allowlist '# empty'
  run_this_rule 'head -n5 file'
  [[ "$output" == *"head"*"-n"* ]]
}

@test "clean when the leading letter of an attached value is allowed" {
  use_allowlist 'head:-n'
  run_this_rule 'head -n5 file'
  expect_clean
}

@test "flags local -a unless local:-a is allowed" {
  use_allowlist '# empty'
  run_this_rule 'local -a items'
  expect_rule_violation noShortFlags 1
}

@test "clean for test operators inside [[ ]]" {
  use_allowlist '# empty'
  run_this_rule '[[ -f "$file" && -d "$dir" && -e "$path" ]]'
  expect_clean
}

@test "clean for test operators after && inside [[ ]]" {
  use_allowlist '# empty'
  run_this_rule '[[ $isDirectory == 1 && $count -eq 0 ]] && return 1'
  expect_clean
}

@test "clean for test operators after || inside [[ ]]" {
  use_allowlist '# empty'
  run_this_rule 'if [[ $# -lt 2 || $# -gt 3 ]]; then'
  expect_clean
}

@test "clean for test operators after a subscript inside [[ ]]" {
  use_allowlist '# empty'
  run_this_rule '[[ "$a" != "" && ${list[(Ie)$a]} -eq 0 ]] && continue'
  expect_clean
}

@test "flags a short flag on the command after a [[ ]] guard" {
  use_allowlist '# empty'
  run_this_rule '[[ $count -eq 0 ]] && ls -l'
  expect_rule_violation noShortFlags 1
}

@test "clean for test operators after if" {
  use_allowlist '# empty'
  run_this_rule 'if [[ -f "$file" ]]; then'
  expect_clean
}

@test "clean for test operators after while" {
  use_allowlist '# empty'
  run_this_rule 'while [[ -d "$dir" ]]; do'
  expect_clean
}

@test "clean for test operators after a negation" {
  use_allowlist '# empty'
  run_this_rule '! [[ -f "$file" ]]'
  expect_clean
}

@test "flags a short flag on the command after if" {
  use_allowlist '# empty'
  run_this_rule 'if ls -l; then'
  [[ "$output" == *"ls"*"-l"* ]]
}

@test "clean for a double dash" {
  use_allowlist '# empty'
  run_this_rule 'git checkout -- file'
  expect_clean
}

@test "clean for a negative number argument" {
  use_allowlist '# empty'
  run_this_rule 'sleep -1'
  expect_clean
}

@test "line number is correct" {
  use_allowlist '# empty'
  run_this_rule '' 'ls -l'
  expect_rule_violation noShortFlags 2
}

@test "clean when an allowlisted command follows an env assignment" {
  use_allowlist 'strftime'
  run_this_rule 'TZ=UTC strftime -r foo'
  expect_clean
}

@test "flags a short flag on the command after an env assignment" {
  use_allowlist '# empty'
  run_this_rule 'TZ=UTC ls -l'
  expect_rule_violation noShortFlags 1
}

@test "clean for test operators next to an arithmetic expansion" {
  use_allowlist '# empty'
  run_this_rule '[ $((flags & 1)) -ne 0 ]'
  expect_clean
}

@test "clean for dashed items of an array assignment" {
  use_allowlist '# empty'
  run_this_rule 'primaries=(-delete -exec)'
  expect_clean
}
