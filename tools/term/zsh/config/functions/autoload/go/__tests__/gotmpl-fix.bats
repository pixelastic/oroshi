bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "sorts Tailwind classes" {
  local file="$BATS_TMP_DIR/index.gohtml"
  printf '<div class="p-4 flex">{{ .Title }}</div>\n' >"$file"

  bats_run_zsh "gotmpl-fix $file"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *'class="flex p-4"'* ]]
}
