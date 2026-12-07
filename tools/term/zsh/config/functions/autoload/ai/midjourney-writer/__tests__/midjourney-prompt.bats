bats_load_library 'helper'

# Mocks llm-prompt and midjourney-fix, which are the collaborators of
# midjourney-prompt. llm-prompt logs one argument per line to
# $BATS_TMP_DIR/llm-prompt.log and prints a canned text. midjourney-fix prefixes
# its stdin with "fixed: " (and prints nothing on empty input, like the real one).
setup() {
  bats_tmp_dir
  REFERENCES_DIR="$OROSHI_ROOT/tools/ai/claude/config/skills/midjourney-writer/references"

  llm-prompt() {
    printf '%s\n' "$@" >"$BATS_TMP_DIR/llm-prompt.log"
    echo "a red cat on a roof"
  }
  midjourney-fix() {
    local prompt="$(cat)"
    [[ "$prompt" == "" ]] && return 1
    echo "fixed: $prompt"
  }
  clipboard-write() { echo "$@" >"$BATS_TMP_DIR/clipboard.log"; }
  bats_mock llm-prompt midjourney-fix clipboard-write
}

@test "prints the fixed prompt returned by llm-prompt" {
  bats_run_zsh "midjourney-prompt 'un chat roux'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "fixed: a red cat on a roof" ]]
}

@test "reads the description from stdin" {
  bats_run_zsh "midjourney-prompt <<<'un chat roux sur un toit'"
  [[ "$status" -eq 0 ]]
  grep --quiet --fixed-strings --line-regexp 'un chat roux sur un toit' "$BATS_TMP_DIR/llm-prompt.log"
}

@test "reads the description from the first argument" {
  bats_run_zsh "midjourney-prompt 'un chat roux sur un toit'"
  [[ "$status" -eq 0 ]]
  grep --quiet --fixed-strings --line-regexp 'un chat roux sur un toit' "$BATS_TMP_DIR/llm-prompt.log"
}

@test "sends both skill references in the system prompt" {
  bats_run_zsh "midjourney-prompt 'un chat roux'"
  local log="$(cat "$BATS_TMP_DIR/llm-prompt.log")"
  [[ "$log" == *"$(cat "$REFERENCES_DIR/prompting.md")"* ]]
  [[ "$log" == *"$(cat "$REFERENCES_DIR/parameters.md")"* ]]
}

@test "asks for the prompt only, without explanation or code fence" {
  bats_run_zsh "midjourney-prompt 'un chat roux'"
  local log="$(cat "$BATS_TMP_DIR/llm-prompt.log")"
  [[ "$log" == *"Output only the prompt"* ]]
}

@test "always uses the anthropic medium model" {
  bats_run_zsh "midjourney-prompt 'un chat roux'"
  [[ "$status" -eq 0 ]]
  [[ "$(grep --after-context=1 --line-regexp -- '--model' "$BATS_TMP_DIR/llm-prompt.log" | sed -n 2p)" == "anthropic/medium" ]]
}

@test "does not let --model change the model" {
  bats_run_zsh "midjourney-prompt --model opus 'un chat roux'"
  [[ "$status" -eq 0 ]]
  [[ "$(grep --after-context=1 --line-regexp -- '--model' "$BATS_TMP_DIR/llm-prompt.log" | sed -n 2p)" == "anthropic/medium" ]]
}

@test "returns 1 when llm-prompt fails" {
  llm-prompt() { return 1; }
  bats_mock llm-prompt

  bats_run_zsh "midjourney-prompt 'un chat roux'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "returns 1 when llm-prompt returns an empty text" {
  llm-prompt() { echo ""; }
  bats_mock llm-prompt

  bats_run_zsh "midjourney-prompt 'un chat roux'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}

@test "does not call clipboard-write" {
  bats_run_zsh "midjourney-prompt 'un chat roux'"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/clipboard.log" ]]
}

@test "copies the fixed prompt to the clipboard with --clipboard" {
  bats_run_zsh "midjourney-prompt --clipboard 'un chat roux'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/clipboard.log")" == "fixed: a red cat on a roof" ]]
}

@test "still prints the fixed prompt with --clipboard" {
  bats_run_zsh "midjourney-prompt --clipboard 'un chat roux'"
  [[ "$output" == "fixed: a red cat on a roof" ]]
}

@test "reads the description from stdin with --clipboard" {
  bats_run_zsh "midjourney-prompt --clipboard <<<'un chat roux sur un toit'"
  grep --quiet --fixed-strings --line-regexp 'un chat roux sur un toit' "$BATS_TMP_DIR/llm-prompt.log"
}

@test "does not call clipboard-write with --clipboard when llm-prompt fails" {
  llm-prompt() { return 1; }
  bats_mock llm-prompt

  bats_run_zsh "midjourney-prompt --clipboard 'un chat roux'"
  [[ "$status" -eq 1 ]]
  [[ ! -f "$BATS_TMP_DIR/clipboard.log" ]]
}
