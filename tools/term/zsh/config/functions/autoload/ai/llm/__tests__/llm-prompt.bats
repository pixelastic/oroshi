bats_load_library 'helper'
bats_load_library 'sandbox-helper'

setup() {
  bats_tmp_dir
}

teardown() {
  sandbox_cleanup
  bats_cleanup
}

# Mock node, so tests never reach the network. It records the arguments and the
# stdin it received, and prints a reply
_mock_node() {
  cat <<'BASH'
  node() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/node.args"
    cat > "$BATS_TMP_DIR/node.stdin"
    echo "mock reply"
  }
BASH
}

# Mock node to fail with a one-line message, like the JavaScript bin does
_mock_node_failure() {
  cat <<'BASH'
  node() {
    cat > /dev/null
    echo "Unknown secret GROQ_API_KEY, set it with: secret-write GROQ_API_KEY" >&2
    return 1
  }
BASH
}

@test "prints only the reply of the model" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b 'say ok'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "mock reply" ]]
}

@test "sends the prompt on stdin, with the model and the system prompt" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b --system 'Be brief' 'say ok'"
  [[ "$(cat "$BATS_TMP_DIR/node.stdin")" == "say ok" ]]
  local args="$(cat "$BATS_TMP_DIR/node.args")"
  [[ "$args" == *"groq/openai/gpt-oss-120b"* ]]
  [[ "$args" == *"Be brief"* ]]
}

@test "reads the prompt from stdin when no argument is given" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b <<<'hello from stdin'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/node.stdin")" == "hello from stdin" ]]
}

@test "handles stdin content larger than max argument length" {
  eval "$(_mock_node)"
  bats_mock node

  head --bytes 300000 /dev/zero | tr '\0' 'a' >"$BATS_TMP_DIR/big.txt"
  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b < $BATS_TMP_DIR/big.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --bytes <"$BATS_TMP_DIR/node.stdin")" -ge 300000 ]]
}

@test "prefers the positional prompt over stdin" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b 'positional' <<<'stdin'"
  [[ "$(cat "$BATS_TMP_DIR/node.stdin")" == "positional" ]]
}

@test "--file reads the prompt from a file, over the argument and stdin" {
  eval "$(_mock_node)"
  bats_mock node

  echo "from file" >"$BATS_TMP_DIR/prompt.txt"
  bats_run_zsh "llm-prompt --file $BATS_TMP_DIR/prompt.txt 'positional' <<<'stdin'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/node.stdin")" == "from file" ]]
}

@test "--file fails on a missing file" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --file $BATS_TMP_DIR/nope.txt 'positional'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"nope.txt"* ]]
  [[ ! -f "$BATS_TMP_DIR/node.args" ]]
}

@test "fails with usage when there is no prompt and no stdin" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b </dev/null"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Usage"* ]]
  [[ ! -f "$BATS_TMP_DIR/node.args" ]]
}

@test "fails with the message of the JavaScript bin, and no output" {
  eval "$(_mock_node_failure)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b 'say ok' 2>/dev/null"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b 'say ok'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "Unknown secret GROQ_API_KEY, set it with: secret-write GROQ_API_KEY" ]]
}

@test "prints its usage on --help" {
  bats_run_zsh "llm-prompt --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"llm-prompt --model"* ]]
}

@test "--small, --medium and --large are shortcuts for --model" {
  eval "$(_mock_node)"
  bats_mock node

  local size
  for size in small medium large; do
    bats_run_zsh "llm-prompt --$size 'say ok'"
    [[ "$status" -eq 0 ]]
    [[ "$(sed --quiet 2p "$BATS_TMP_DIR/node.args")" == "$size" ]]
  done
}

@test "sends no model when none is given, so the default applies" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt 'say ok'"
  [[ "$status" -eq 0 ]]
  [[ "$(sed --quiet 2p "$BATS_TMP_DIR/node.args")" == "" ]]
}

@test "fails when a size flag and --model are both given" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --small --model groq/openai/gpt-oss-120b 'say ok'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"--small"* ]]
  [[ ! -f "$BATS_TMP_DIR/node.args" ]]
}

@test "fails when two size flags are given" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --small --large 'say ok'"
  [[ "$status" -eq 1 ]]
  [[ ! -f "$BATS_TMP_DIR/node.args" ]]
}

# Uses the real network
# bats test_tags=slow
@test "answers with the Anthropic provider outside the sandbox" {
  bats_run_zsh "llm-prompt --model anthropic/small 'Reply with the word pong'"
  [[ "$status" -eq 0 ]]
  [[ "${output,,}" == *"pong"* ]]
}

# Uses the real network
# bats test_tags=slow
@test "answers with the Anthropic provider inside the sandbox" {
  sandbox_fail_if_sandboxed
  sandbox_project_dir 'llm-prompt'
  build_phantom_profile

  bats_sandbox_run_phantom zsh -c "llm-prompt --model anthropic/small 'Reply with the word pong'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0],,}" == *"pong"* ]]
}

# Uses the real network
# bats test_tags=slow
@test "answers with the Groq provider outside the sandbox" {
  bats_run_zsh "llm-prompt --small 'Reply with the word pong'"
  [[ "$status" -eq 0 ]]
  [[ "${output,,}" == *"pong"* ]]
}

# Uses the real network
# bats test_tags=slow
@test "answers with the Groq provider inside the sandbox" {
  sandbox_fail_if_sandboxed
  sandbox_project_dir 'llm-prompt'
  build_phantom_profile

  bats_sandbox_run_phantom zsh -c "llm-prompt --small 'Reply with the word pong'"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0],,}" == *"pong"* ]]
}

@test "--json is passed to the JavaScript bin, with --stats when given" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --json 'say ok'"
  [[ "$status" -eq 0 ]]
  [[ "$(sed --quiet 4p "$BATS_TMP_DIR/node.args")" == "0" ]]
  [[ "$(sed --quiet 5p "$BATS_TMP_DIR/node.args")" == "1" ]]

  bats_run_zsh "llm-prompt --json --stats 'say ok'"
  [[ "$(sed --quiet 4p "$BATS_TMP_DIR/node.args")" == "1" ]]
  [[ "$(sed --quiet 5p "$BATS_TMP_DIR/node.args")" == "1" ]]
}

@test "passes no --json to the JavaScript bin by default" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt 'say ok'"
  [[ "$(sed --quiet 5p "$BATS_TMP_DIR/node.args")" == "0" ]]
}

@test "--json fails with a message on stderr and nothing on stdout" {
  bats_run_zsh "llm-prompt --json --stats --model nope/model 'say ok' 2>/dev/null"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]

  bats_run_zsh "llm-prompt --json --model nope/model 'say ok'"
  [[ "$status" -eq 1 ]]
  [[ "$output" != "" ]]
}

@test "--json --stats prints the truncated flag of a cut-off reply, and exits with 0" {
  node() {
    cat > /dev/null
    echo '{"response":"","stats":{"outputTokens":16384},"truncated":true}'
  }
  bats_mock node

  bats_run_zsh "llm-prompt --json --stats 'say ok'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.truncated' <<<"$output")" == "true" ]]
  [[ "$(jq --raw-output '.stats.outputTokens' <<<"$output")" == "16384" ]]
}

@test "fails on a cut-off reply without --json" {
  node() {
    cat > /dev/null
    echo "The model reply was cut off at the token limit" >&2
    return 1
  }
  bats_mock node

  bats_run_zsh "llm-prompt --stats 'say ok' 2>&1"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "The model reply was cut off at the token limit" ]]
}
