bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Mock git-directory-root to return a known path
  git-directory-root() { echo "/project"; }
  fd() { printf 'config/settings.yml\n'; }
  bats_mock git-directory-root fd
}

# fzf-source

@test "--source: first field is the absolute filepath" {
  bats_run_zsh "fzf-yml-files --source"
  [[ "$status" -eq 0 ]]
  local firstField="${output%%▮*}"
  [[ "$firstField" = "/project/config/settings.yml" ]]
}

@test "--source: second field is ANSI-colored" {
  bats_run_zsh "fzf-yml-files --source"
  [[ "$status" -eq 0 ]]
  local secondField="${output##*▮}"
  [[ "$secondField" == *$'\e['* ]]
}

@test "--source: only searches for yml files" {
  fd() { printf '%s\n' "$@" > "$BATS_TMP_DIR/fd-args"; }
  bats_mock fd
  bats_run_zsh "fzf-yml-files --source"
  [[ "$status" -eq 0 ]]
  local args="$(cat "$BATS_TMP_DIR/fd-args")"
  [[ "$args" == *$'--extension\nyml'* ]]
  [[ "$args" != *yaml* ]]
}

@test "--source: outputs nothing when no yml files exist" {
  fd() { echo ""; }
  bats_mock fd
  bats_run_zsh "fzf-yml-files --source"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

# fzf-options

@test "--options: prints the fzf options" {
  bats_run_zsh "fzf-yml-files --options"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"--delimiter=▮"* ]]
  [[ "$output" == *"--preview=bin-zsh fzf-yml-files --preview {1}"* ]]
}

# fzf-postprocess

@test "--postprocess: prints the filepath of the selection" {
  bats_run_zsh "printf '/project/config/settings.yml▮settings.yml\n' | fzf-yml-files --postprocess"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "/project/config/settings.yml" ]]
}
