bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Stub the secret store: only YOUTUBE_API_KEY is stored
  secret-get() { [[ "$1" == YOUTUBE_API_KEY ]] && printf 'stored-key'; }
  curl() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/curl_args.txt"
    echo '{"items":[{"id":{"channelId":"UC123"}}]}'
  }
  bats_mock secret-get curl
}

@test "returns the channel id of the first result" {
  bats_run_zsh "youtube-channel-id Miscast"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "UC123" ]]
}

@test "sends the YOUTUBE_API_KEY secret as key parameter" {
  bats_run_zsh "youtube-channel-id Miscast"
  [[ "$(cat "$BATS_TMP_DIR/curl_args.txt")" == *"key=stored-key"* ]]
}

@test "fails with the message of secret-get when the secret is missing" {
  secret-get() {
    echo "Unknown secret $1, set it with: secret-set $1" >&2
    return 1
  }
  bats_mock secret-get

  bats_run_zsh "youtube-channel-id Miscast"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"secret-set YOUTUBE_API_KEY"* ]]
  [[ ! -f "$BATS_TMP_DIR/curl_args.txt" ]]
}
