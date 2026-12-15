bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Fake curl prints the header block Groq returns, whatever the request
  secret-read() { printf "stored-key"; }
  curl() {
    printf 'HTTP/2 400 \r\n'
    printf 'x-ratelimit-limit-requests: 100\r\n'
    printf 'x-ratelimit-remaining-requests: 37\r\n'
    printf 'x-ratelimit-reset-requests: 23h45m36s\r\n'
  }
  bats_mock secret-read curl
}

@test "shows the daily limit, usage and reset time" {
  bats_run_zsh "groq-rate-limit"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"37 / 100"* ]]
  [[ "$output" == *"63 used"* ]]
  [[ "$output" == *"23h45m36s"* ]]
}

@test "reads the GROQ_API_KEY_STT secret by default" {
  secret-read() { [[ "$1" == GROQ_API_KEY_STT ]] && printf 'stored-key'; }
  curl() { printf "%s\n" "$@" > "$BATS_TMP_DIR/args.txt"; }
  bats_mock secret-read curl
  bats_run_zsh "groq-rate-limit"
  [[ "$(cat "$BATS_TMP_DIR/args.txt")" == *"Authorization: Bearer stored-key"* ]]
}

@test "sends the model given with --model" {
  curl() { printf "%s\n" "$@" > "$BATS_TMP_DIR/args.txt"; }
  bats_mock curl
  bats_run_zsh "groq-rate-limit --model whisper-large-v3-turbo"
  [[ "$(cat "$BATS_TMP_DIR/args.txt")" == *"model=whisper-large-v3-turbo"* ]]
}

@test "fails when the response has no rate limit header" {
  curl() { printf 'HTTP/2 401 \r\n'; }
  bats_mock curl
  bats_run_zsh "groq-rate-limit"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"No rate limit header"* ]]
}
