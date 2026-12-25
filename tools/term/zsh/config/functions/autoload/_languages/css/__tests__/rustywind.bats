bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "sorts classes from any folder" {
  local file="$BATS_TMP_DIR/index.html"
  printf '<div class="p-4 flex"></div>\n' >"$file"

  bats_run_zsh "cd /usr && rustywind --write $file"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$file")" == '<div class="flex p-4"></div>' ]]
}
