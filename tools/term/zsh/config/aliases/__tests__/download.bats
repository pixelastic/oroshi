bats_load_library 'helper'

@test "dll runs dl-list" {
  bats_run_zsh "source '$BATS_TEST_DIRNAME/../download.zsh' && alias dll"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "dll=dl-list" ]]
}

@test "dllc runs dl-list --clear" {
  bats_run_zsh "source '$BATS_TEST_DIRNAME/../download.zsh' && alias dllc"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "dllc='dl-list --clear'" ]]
}
