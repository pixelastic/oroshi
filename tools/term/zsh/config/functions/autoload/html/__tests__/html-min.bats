bats_load_library 'helper'

setup() {
  bats_tmp_dir

  cat >"$BATS_TMP_DIR/input.html" <<'HTML'
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html>
  <body>
    <!-- A comment -->
    <form method="get" class="search">
      <p>Hello   world</p>
    </form>
  </body>
</html>
HTML

  expected='<!doctype html><html><body><form class=search><p>Hello world</p></form></body></html>'
}

@test "minifies a file passed as argument, from any folder" {
  bats_run_zsh "cd $BATS_TMP_DIR && html-min input.html"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$expected" ]]
}

@test "minifies its standard input" {
  bats_run_zsh "html-min < $BATS_TMP_DIR/input.html"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "$expected" ]]
}
