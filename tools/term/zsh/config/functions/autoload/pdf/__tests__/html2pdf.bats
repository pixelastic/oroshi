bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Copy the input into the output, to see what was converted
  wkhtmltopdf() {
    local input="${*: -2:1}"
    cp "${input#file://}" "${@[-1]}"
  }
  bats_mock wkhtmltopdf
}

@test "html2pdf writes <name>.pdf and leaves no temporary file" {
  echo "<p>hello</p>" > "$BATS_TMP_DIR/été.html"
  bats_run_zsh "cd $BATS_TMP_DIR && html2pdf été.html"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/été.pdf")" == "<p>hello</p>" ]]
  [[ -z "$(find "$BATS_TMP_DIR" -name "*tmp*")" ]]
}

@test "html2pdf leaves no file after a failure" {
  wkhtmltopdf() {
    echo "partial" > "${@[-1]}"
    return 1
  }
  bats_mock wkhtmltopdf
  echo "<p>hello</p>" > "$BATS_TMP_DIR/a.html"
  bats_run_zsh "cd $BATS_TMP_DIR && html2pdf a.html"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$BATS_TMP_DIR/a.pdf" ]]
  [[ -z "$(find "$BATS_TMP_DIR" -name "*tmp*")" ]]
}
