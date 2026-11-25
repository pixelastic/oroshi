bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source $OROSHI_ROOT/tools/term/zsh/config/keybindings/ctrl-r.zsh"
}


# binding

@test "binding: ^R is bound to the history widget" {
  bats_run_zsh "${sourcePrefix}; bindkey '^R'"
  [[ "$status" -eq 0 ]]
  [[ "$output" = *"oroshi-ctrl-r-widget"* ]]
}


# oroshi-ctrl-r-widget

@test "widget: appends the selected history entry to LBUFFER" {
  ctrl-r() { echo "git status"; }
  bats_mock ctrl-r

  bats_run_zsh "${sourcePrefix}; LBUFFER=''; oroshi-ctrl-r-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "git status " ]]
}

@test "widget: returns 1 when picker returns empty selection" {
  ctrl-r() { printf ''; }
  bats_mock ctrl-r

  bats_run_zsh "${sourcePrefix}; LBUFFER=''; oroshi-ctrl-r-widget"
  [[ "$status" -eq 1 ]]
}
