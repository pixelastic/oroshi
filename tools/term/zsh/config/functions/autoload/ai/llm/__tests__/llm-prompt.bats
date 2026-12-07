bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Fake OROSHI_ROOT with fake key files, so tests never load the real keys
  bats_mock_env OROSHI_ROOT "$BATS_TMP_DIR/oroshi"
  bats_mock_env HOST "test-host"
  GROQ_CONFIG="$BATS_TMP_DIR/oroshi/private/config/term/zsh/local/test-host/groq.zsh"
  mkdir -p "$(dirname "$GROQ_CONFIG")"
  echo "export GROQ_API_KEY=test-key-abc" >"$GROQ_CONFIG"
  echo "export ANTHROPIC_API_KEY=test-anthropic-key" >"$(dirname "$GROQ_CONFIG")/anthropic.zsh"
}

# Mock node, so tests never reach the network. It records the arguments, the
# stdin and the API key it received, and prints a reply
_mock_node() {
  cat <<'BASH'
  node() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/node.args"
    cat > "$BATS_TMP_DIR/node.stdin"
    printf '%s' "$GROQ_API_KEY" > "$BATS_TMP_DIR/node.key"
    printf '%s' "$ANTHROPIC_API_KEY" > "$BATS_TMP_DIR/node.anthropic-key"
    echo "mock reply"
  }
BASH
}

# Mock node to fail with a one-line message, like the JavaScript bin does
_mock_node_failure() {
  cat <<'BASH'
  node() {
    cat > /dev/null
    echo "Missing API key, set GROQ_API_KEY" >&2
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

@test "loads the provider key file, for non-interactive shells" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model groq/openai/gpt-oss-120b 'say ok'"
  [[ "$(cat "$BATS_TMP_DIR/node.key")" == "test-key-abc" ]]
}

@test "loads the Anthropic key file too" {
  eval "$(_mock_node)"
  bats_mock node

  bats_run_zsh "llm-prompt --model anthropic/claude-haiku-4-5-20251001 'say ok'"
  [[ "$(cat "$BATS_TMP_DIR/node.anthropic-key")" == "test-anthropic-key" ]]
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
  [[ "$output" == "Missing API key, set GROQ_API_KEY" ]]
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
