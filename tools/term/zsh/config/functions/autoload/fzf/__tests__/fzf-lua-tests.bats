bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Mock git-directory-root to return a known path
  git-directory-root() { echo "/project"; }
  fd() { printf 'lua/__tests__/main_spec.lua\n'; }
  bats_mock git-directory-root fd
}

# fzf-source

@test "--source: first field is absolute filepath to a *_spec.lua file" {
  bats_run_zsh "fzf-lua-tests --source"
  [[ "$status" -eq 0 ]]
  local firstField="${output%%▮*}"
  [[ "$firstField" = "/project/lua/__tests__/main_spec.lua" ]]
}

@test "--source: second field is ANSI-colored" {
  bats_run_zsh "fzf-lua-tests --source"
  [[ "$status" -eq 0 ]]
  local secondField="${output##*▮}"
  [[ "$secondField" == *$'\e['* ]]
}

@test "--source: outputs nothing when no test files exist" {
  fd() { echo ""; }
  bats_mock fd
  bats_run_zsh "fzf-lua-tests --source"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}
