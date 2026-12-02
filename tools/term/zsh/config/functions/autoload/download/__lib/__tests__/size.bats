bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/size.zsh'"
}

@test "turns a byte count into a value of 3 chars and a unit" {
  bats_run_zsh "$sourcePrefix && __dlSizeCell 2048"
  [[ "$(bats_strip_ansi "$output")" == "2.0K" ]]
  bats_run_zsh "$sourcePrefix && __dlSizeCell 284164096"
  [[ "$(bats_strip_ansi "$output")" == "271M" ]]
}

@test "pads a size under 1K, with a blank unit" {
  bats_run_zsh "$sourcePrefix && __dlSizeCell 5"
  [[ "$(bats_strip_ansi "$output")" == "  5 " ]]
}

@test "keeps a value of 3 chars at the edge of a unit" {
  bats_run_zsh "$sourcePrefix && __dlSizeCell 999"
  [[ "$(bats_strip_ansi "$output")" == "999 " ]]
  bats_run_zsh "$sourcePrefix && __dlSizeCell 1023"
  [[ "$(bats_strip_ansi "$output")" == "1.0K" ]]
  bats_run_zsh "$sourcePrefix && __dlSizeCell 1023999"
  [[ "$(bats_strip_ansi "$output")" == "1.0M" ]]
}

@test "prints a dash for an unknown size" {
  bats_run_zsh "$sourcePrefix && __dlSizeCell ''"
  [[ "$(bats_strip_ansi "$output")" == "  - " ]]
}
