bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Record the arguments instead of extracting anything
  pdftotext() {
    echo "$*" > "${@[-1]}"
  }

  pdf-page-count() { echo 10; }
  bats_mock pdftotext pdf-page-count

  echo "%PDF" > "$BATS_TMP_DIR/a.pdf"
}

@test "pdf2txt writes <name>.txt next to the source" {
  bats_run_zsh "cd $BATS_TMP_DIR && pdf2txt a.pdf"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/a.txt" ]]
}

@test "pdf2txt passes --pages and --keepLayout to pdftotext" {
  bats_run_zsh "cd $BATS_TMP_DIR && pdf2txt --pages 5-7 --keepLayout a.pdf"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/a.txt")" == "-layout -f 5 -l 7 "* ]]
}

@test "pdf2txt fails on a page out of bounds" {
  bats_run_zsh "cd $BATS_TMP_DIR && pdf2txt --pages 12 a.pdf"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Page 12 not found"* ]]
  [[ ! -e "$BATS_TMP_DIR/a.txt" ]]
}
