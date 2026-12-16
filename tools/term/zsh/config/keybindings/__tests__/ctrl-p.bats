bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source $OROSHI_ROOT/tools/term/zsh/config/keybindings/ctrl-p.zsh"
}


# oroshi-ctrl-p-widget dispatch

@test "widget: dispatches to ctrl-p when LBUFFER is empty" {
  ctrl-p() { echo "src/file.ts"; }
  bats_mock ctrl-p

  bats_run_zsh "${sourcePrefix}; LBUFFER=''; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "src/file.ts " ]]
}

@test "widget: dispatches to fzf-git-files-dirty-stageable when first word is vfa" {
  fzf-git-files-dirty-stageable() { echo "src/file.ts"; }
  bats_mock fzf-git-files-dirty-stageable

  bats_run_zsh "${sourcePrefix}; LBUFFER='vfa '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "vfa src/file.ts " ]]
}

@test "widget: joins multiple selected files with spaces" {
  fzf-git-files-dirty-stageable() { printf 'src/a.ts\nsrc/b.ts'; }
  bats_mock fzf-git-files-dirty-stageable

  bats_run_zsh "${sourcePrefix}; LBUFFER='vfa '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "vfa src/a.ts src/b.ts " ]]
}

@test "widget: returns 1 when picker returns empty selection" {
  ctrl-p() { printf ''; }
  bats_mock ctrl-p

  bats_run_zsh "${sourcePrefix}; LBUFFER=''; oroshi-ctrl-p-widget"
  [[ "$status" -eq 1 ]]
}

@test "widget: quotes single file path containing spaces" {
  ctrl-p() { echo "my file.pdf"; }
  bats_mock ctrl-p

  bats_run_zsh "${sourcePrefix}; LBUFFER=''; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "'my file.pdf' " ]]
}

@test "widget: quotes only paths with spaces in multi-select" {
  ctrl-p() { printf 'src/a.ts\nmy file.pdf'; }
  bats_mock ctrl-p

  bats_run_zsh "${sourcePrefix}; LBUFFER=''; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "src/a.ts 'my file.pdf' " ]]
}

@test "widget: dispatches to fzf-allowlist-add when first word is allowlist-add" {
  fzf-allowlist-add() { echo "jq"; }
  bats_mock fzf-allowlist-add

  bats_run_zsh "${sourcePrefix}; LBUFFER='allowlist-add '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "allowlist-add jq " ]]
}

@test "widget: dispatches to fzf-helpers when first word is helper-documentation" {
  fzf-helpers() { echo "json-lint"; }
  bats_mock fzf-helpers

  bats_run_zsh "${sourcePrefix}; LBUFFER='helper-documentation '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "helper-documentation json-lint " ]]
}

@test "widget: dispatches to fzf-helpers when first word is helper-description" {
  fzf-helpers() { echo "json-lint"; }
  bats_mock fzf-helpers

  bats_run_zsh "${sourcePrefix}; LBUFFER='helper-description '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "helper-description json-lint " ]]
}

@test "widget: dispatches to fzf-helpers when first word is helper-path" {
  fzf-helpers() { echo "json-lint"; }
  bats_mock fzf-helpers

  bats_run_zsh "${sourcePrefix}; LBUFFER='helper-path '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "helper-path json-lint " ]]
}

@test "widget: keeps allowlist-add picker after an argument is already typed" {
  fzf-allowlist-add() { echo "rg"; }
  bats_mock fzf-allowlist-add

  bats_run_zsh "${sourcePrefix}; LBUFFER='allowlist-add jq '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "allowlist-add jq rg " ]]
}

@test "widget: keeps js-test picker after an argument is already typed" {
  fzf-js-tests() { echo "src/b.test.js"; }
  bats_mock fzf-js-tests

  bats_run_zsh "${sourcePrefix}; LBUFFER='js-test src/a.test.js '; oroshi-ctrl-p-widget; echo \$LBUFFER"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "js-test src/a.test.js src/b.test.js " ]]
}
