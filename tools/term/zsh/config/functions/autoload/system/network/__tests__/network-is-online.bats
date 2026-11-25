bats_load_library 'helper'

setup() {
  bats_tmp_dir
}

@test "exits 0 when the request succeeds" {
  curl() { return 0; }
  bats_mock curl

  bats_run_zsh "network-is-online"
  [[ "$status" -eq 0 ]]
}

@test "exits 1 and prints nothing when the request fails" {
  curl() { return 22; }
  bats_mock curl

  bats_run_zsh "network-is-online"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "exits 1 and prints nothing when the request times out" {
  curl() { return 28; }
  bats_mock curl

  bats_run_zsh "network-is-online"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "prints nothing when the request succeeds" {
  curl() {
    echo "body"
    return 0
  }
  bats_mock curl

  bats_run_zsh "network-is-online"
  [[ "$output" == "" ]]
}

@test "requests NETWORK_TEST_URL when it is set" {
  curl() { echo "$@" >"$BATS_TMP_DIR/curl-args"; }
  bats_mock curl
  bats_mock_env NETWORK_TEST_URL "http://example.test/ping"

  bats_run_zsh "network-is-online"
  [[ "$(<"$BATS_TMP_DIR/curl-args")" == *"http://example.test/ping"* ]]
}
