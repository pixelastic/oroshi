bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Stub the raw list to record its arguments, then print canned lines
  gslide-slide-list-raw() {
    print -r -- "$@" >"$BATS_TMP_DIR/raw-args"
    echo "p▮1▮Welcome▮false"
    echo "g1▮2▮▮true"
    echo "g2▮3▮Roadmap▮false"
  }
  # A wide terminal, so that `table` does not truncate the rows
  terminal-width() { REPLY=200; }
  bats_mock gslide-slide-list-raw terminal-width
  bats_mock_env "BATS_TMP_DIR" "$BATS_TMP_DIR"
}

@test "passes the flags to the raw list as received" {
  bats_run_zsh "gslide-slide-list deckA --account perso"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/raw-args")" == "deckA --account perso" ]]
}

@test "shows one row per Slide, in order, with aligned columns" {
  bats_run_zsh "gslide-slide-list deckA | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "${lines[0]}" == "p   1  Welcome" ]]
  [[ "${lines[2]}" == "g2  3  Roadmap" ]]
}

@test "marks a skipped Slide with an icon" {
  bats_run_zsh "icons-load-definitions; gslide-slide-list deckA | text-ansi-remove | grep --fixed-strings \"\$ICONS[gslide-slide-skipped]\""
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == g1* ]]
}

@test "colors the id" {
  bats_run_zsh "gslide-slide-list deckA"
  [[ "${lines[0]}" == *$'\e['*"p"*$'\e[0m'* ]]
}

@test "prints nothing and exits non-zero when there is no Slide" {
  gslide-slide-list-raw() {
    echo ""
  }
  bats_mock gslide-slide-list-raw

  bats_run_zsh "gslide-slide-list deckA"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}
