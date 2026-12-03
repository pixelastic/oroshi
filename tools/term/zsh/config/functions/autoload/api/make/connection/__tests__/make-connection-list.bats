bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Stub the raw list to record its arguments, then print canned lines
  make-connection-list-raw() {
    print -r -- "$@" >"$BATS_TMP_DIR/raw-args"
    echo "101▮Airtable perso▮Airtable▮2027-01-01T00:00:00.000Z▮11▯12▮#fccd48"
    echo "102▮Slack▮Slack▮▮▮#2c0058"
  }
  bats_mock make-connection-list-raw
  bats_mock_env "BATS_TMP_DIR" "$BATS_TMP_DIR"
}

@test "passes the flags to the raw list as received" {
  bats_run_zsh "make-connection-list air --limit 10"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/raw-args")" == "air --limit 10" ]]
}

@test "shows one row per Connection, without the theme, with aligned columns" {
  bats_run_zsh "make-connection-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "101  Airtable perso  Airtable  2027-01-01T00:00:00.000Z  11, 12" ]]
  [[ "${lines[1]}" == "102  Slack           Slack" ]]
}

@test "colors the Connection ID with its theme" {
  bats_run_zsh "make-connection-list"
  [[ "${lines[0]}" == $'\e[38;2;252;205;72m101\e[0m  Airtable perso'* ]]
  [[ "${lines[1]}" == $'\e[38;2;44;0;88m102\e[0m  Slack'* ]]
}

@test "prints nothing and exits non-zero without Connections" {
  make-connection-list-raw() {
    echo ""
  }
  bats_mock make-connection-list-raw

  bats_run_zsh "make-connection-list nothing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}

@test "exits non-zero when the raw list fails" {
  make-connection-list-raw() {
    echo "MAKE_CREDENTIALS_MISSING" >&2
    return 1
  }
  bats_mock make-connection-list-raw

  bats_run_zsh "make-connection-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"MAKE_CREDENTIALS_MISSING"* ]]
}
