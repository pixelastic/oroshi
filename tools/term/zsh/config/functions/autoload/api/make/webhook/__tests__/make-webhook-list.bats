bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Stub the raw list to record its arguments, then print canned lines
  make-webhook-list-raw() {
    print -r -- "$@" >"$BATS_TMP_DIR/raw-args"
    echo "101▮Sync hook▮https://hook.eu1.make.com/abc▮true▮925"
    echo "102▮Backup hook▮https://hook.eu1.make.com/def▮false▮"
  }
  bats_mock make-webhook-list-raw
  bats_mock_env "BATS_TMP_DIR" "$BATS_TMP_DIR"
}

@test "passes the flags to the raw list as received" {
  bats_run_zsh "make-webhook-list sync --limit 10"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/raw-args")" == "sync --limit 10" ]]
}

@test "shows the same rows as the raw list, with aligned columns" {
  bats_run_zsh "make-webhook-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "101  Sync hook    https://hook.eu1.make.com/abc  true   925" ]]
  [[ "${lines[1]}" == "102  Backup hook  https://hook.eu1.make.com/def  false" ]]
}

@test "colors only the Webhook ID" {
  bats_run_zsh "make-webhook-list"
  [[ "${lines[0]}" == $'\e['*"101"*$'\e[0m  Sync hook'* ]]
}

@test "prints nothing and exits non-zero without Webhooks" {
  make-webhook-list-raw() {
    echo ""
  }
  bats_mock make-webhook-list-raw

  bats_run_zsh "make-webhook-list nothing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}

@test "exits non-zero when the raw list fails" {
  make-webhook-list-raw() {
    echo "MAKE_CREDENTIALS_MISSING" >&2
    return 1
  }
  bats_mock make-webhook-list-raw

  bats_run_zsh "make-webhook-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"MAKE_CREDENTIALS_MISSING"* ]]
}
