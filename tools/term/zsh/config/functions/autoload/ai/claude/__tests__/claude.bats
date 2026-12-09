bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Mock OROSHI_ROOT with a fake claude binary
  bats_mock_env OROSHI_ROOT "$BATS_TMP_DIR/oroshi"
  mkdir -p "$BATS_TMP_DIR/oroshi/node_modules/.bin"
  printf '#!/bin/zsh\nexit 0\n' > "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  chmod +x "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"

  # Mock collaborators by default: no-op cleanup, binary has the patch marker
  kitty-tab-notification-remove() { :; }
  claude-is-color-patched() { return 0; }
  claude-is-suggestion-patched() { return 0; }
  bats_mock kitty-tab-notification-remove claude-is-color-patched claude-is-suggestion-patched

  # Run under a fake nono and keep its profile link out of the real config
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  _fake_nono
}

@test "runs claude binary from OROSHI_ROOT node_modules" {
  printf '#!/bin/zsh\ntouch "$BATS_TMP_DIR/binary-called"\n' > "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  chmod +x "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"

  bats_run_zsh "claude"

  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/binary-called" ]]
}

@test "calls kitty-tab-notification-remove after exit" {
  kitty-tab-notification-remove() { touch "$BATS_TMP_DIR/remove-called"; }
  bats_mock kitty-tab-notification-remove

  bats_run_zsh "claude"

  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/remove-called" ]]
}

# --- Syntax patch before launch ---

# Fake generate-syntax that logs its call, and a fake binary that logs its args
_fake_generate_syntax() {
  local exitCode="${1:-0}"
  local syntaxDir="$BATS_TMP_DIR/oroshi/tools/ai/claude/config/patch/syntax"
  mkdir -p "$syntaxDir"
  printf '#!/bin/zsh\necho generate-syntax >> "$BATS_TMP_DIR/calls.txt"\nexit %s\n' "$exitCode" > "$syntaxDir/generate-syntax"
  chmod +x "$syntaxDir/generate-syntax"
}

_fake_binary_logging_calls() {
  printf '#!/bin/zsh\necho "binary $*" >> "$BATS_TMP_DIR/calls.txt"\n' > "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  chmod +x "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
}

_mock_unpatched() {
  claude-is-color-patched() { return 1; }
  bats_mock claude-is-color-patched
}

@test "prints the patching notice when the binary has no marker" {
  _mock_unpatched
  _fake_generate_syntax

  bats_run_zsh "claude"

  [[ "$output" == *"Patching Claude Code syntax…"* ]]
}

@test "runs generate-syntax once when the binary has no marker" {
  _mock_unpatched
  _fake_generate_syntax

  bats_run_zsh "claude"

  [[ "$(grep --count generate-syntax "$BATS_TMP_DIR/calls.txt")" -eq 1 ]]
}

@test "launches claude after the patch" {
  _mock_unpatched
  _fake_generate_syntax
  _fake_binary_logging_calls

  bats_run_zsh "claude"

  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == $'generate-syntax\nbinary ' ]]
}

@test "does not run generate-syntax when the binary has the marker" {
  _fake_generate_syntax

  bats_run_zsh "claude"

  [[ ! -f "$BATS_TMP_DIR/calls.txt" ]]
}

@test "does not print the notice when the binary has the marker" {
  _fake_generate_syntax

  bats_run_zsh "claude"

  [[ "$output" != *"Patching"* ]]
}

@test "launches claude when the binary has the marker" {
  _fake_binary_logging_calls

  bats_run_zsh "claude"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == "binary " ]]
}

@test "prints the error message when the patch fails" {
  _mock_unpatched
  _fake_generate_syntax 1

  bats_run_zsh "claude"

  [[ "$output" == *"✘ Could not patch Claude Code syntax colors"* ]]
}

@test "still launches claude when the patch fails" {
  _mock_unpatched
  _fake_generate_syntax 1
  _fake_binary_logging_calls

  bats_run_zsh "claude"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == $'generate-syntax\nbinary ' ]]
}

@test "forwards the arguments to claude when the patch fails" {
  _mock_unpatched
  _fake_generate_syntax 1
  _fake_binary_logging_calls

  bats_run_zsh "claude --resume abc"

  [[ "$(tail -n 1 "$BATS_TMP_DIR/calls.txt")" == "binary --resume abc" ]]
}

# --- Suggestion key patch before launch ---

_fake_generate_suggestion() {
  local exitCode="${1:-0}"
  local suggestionDir="$BATS_TMP_DIR/oroshi/tools/ai/claude/config/patch/suggestion"
  mkdir -p "$suggestionDir"
  printf '#!/bin/zsh\necho generate-suggestion >> "$BATS_TMP_DIR/calls.txt"\nexit %s\n' "$exitCode" > "$suggestionDir/generate-suggestion"
  chmod +x "$suggestionDir/generate-suggestion"
}

_mock_suggestion_unpatched() {
  claude-is-suggestion-patched() { return 1; }
  bats_mock claude-is-suggestion-patched
}

@test "runs generate-suggestion when the suggestion key is not patched" {
  _mock_suggestion_unpatched
  _fake_generate_suggestion

  bats_run_zsh "claude"

  [[ "$(grep --count generate-suggestion "$BATS_TMP_DIR/calls.txt")" -eq 1 ]]
}

@test "prints the suggestion patching notice when the key is not patched" {
  _mock_suggestion_unpatched
  _fake_generate_suggestion

  bats_run_zsh "claude"

  [[ "$output" == *"Patching Claude Code suggestion key…"* ]]
}

@test "does not run generate-suggestion when the suggestion key is patched" {
  _fake_generate_suggestion

  bats_run_zsh "claude"

  [[ ! -f "$BATS_TMP_DIR/calls.txt" ]]
}

@test "prints the error message and still launches claude when the suggestion patch fails" {
  _mock_suggestion_unpatched
  _fake_generate_suggestion 1
  _fake_binary_logging_calls

  bats_run_zsh "claude"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"✘ Could not patch Claude Code suggestion key"* ]]
  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == $'generate-suggestion\nbinary ' ]]
}

@test "still runs the color patch when the suggestion patch fails" {
  _mock_unpatched
  _mock_suggestion_unpatched
  _fake_generate_syntax
  _fake_generate_suggestion 1

  bats_run_zsh "claude"

  [[ "$(grep --count generate-syntax "$BATS_TMP_DIR/calls.txt")" -eq 1 ]]
}

@test "still runs the suggestion patch when the color patch fails" {
  _mock_unpatched
  _mock_suggestion_unpatched
  _fake_generate_syntax 1
  _fake_generate_suggestion

  bats_run_zsh "claude"

  [[ "$(grep --count generate-suggestion "$BATS_TMP_DIR/calls.txt")" -eq 1 ]]
}

# --- Sandbox ---

# Fake nono that logs its args, then runs the command after the `--`
_fake_nono() {
  nono() {
    echo "nono $*" >> "$BATS_TMP_DIR/nono-calls.txt"
    while [[ "$1" != "--" ]]; do shift; done
    shift
    "$@"
  }
  bats_mock nono
}

@test "runs claude inside nono with the oroshi profile" {
  _fake_binary_logging_calls

  bats_run_zsh "cd $BATS_TMP_DIR && claude --resume abc"

  local profile="$BATS_TMP_DIR/oroshi/private/config/ai/nono/oroshi.json"
  local binary="$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  [[ "$(cat "$BATS_TMP_DIR/nono-calls.txt")" == "nono run --allow-cwd --profile $profile -- $binary --resume abc" ]]
  [[ "$(tail -n 1 "$BATS_TMP_DIR/calls.txt")" == "binary --resume abc" ]]
}

@test "grants nono write access to the git folder of the current repo" {
  _fake_binary_logging_calls
  mkdir -p "$BATS_TMP_DIR/repo"
  git init --quiet "$BATS_TMP_DIR/repo"

  bats_run_zsh "cd $BATS_TMP_DIR/repo && claude --resume abc"

  local profile="$BATS_TMP_DIR/oroshi/private/config/ai/nono/oroshi.json"
  local binary="$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  [[ "$(cat "$BATS_TMP_DIR/nono-calls.txt")" == "nono run --allow-cwd --allow $BATS_TMP_DIR/repo/.git --profile $profile -- $binary --resume abc" ]]
}

@test "links the base profile where nono looks up profile names" {
  mkdir -p "$BATS_TMP_DIR/oroshi/tools/ai/nono" "$BATS_TMP_DIR/config"
  echo '{}' > "$BATS_TMP_DIR/oroshi/tools/ai/nono/oroshi-base.json"

  bats_run_zsh "claude"

  [[ "$(readlink "$BATS_TMP_DIR/config/nono/profiles/oroshi-base.json")" == "$BATS_TMP_DIR/oroshi/tools/ai/nono/oroshi-base.json" ]]
}

@test "skips nono and hides the flag from claude when --no-sandbox is passed" {
  _fake_binary_logging_calls

  bats_run_zsh "claude --no-sandbox --resume abc"

  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == "binary --resume abc" ]]
  [[ ! -f "$BATS_TMP_DIR/nono-calls.txt" ]]
}

@test "flags the session as sudo when --no-sandbox is passed" {
  printf '#!/bin/zsh\necho "sudo=$OROSHI_CLAUDE_SUDO" >> "$BATS_TMP_DIR/calls.txt"\n' > "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  chmod +x "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"

  bats_run_zsh "claude --no-sandbox"

  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == "sudo=1" ]]
}

@test "does not flag the session as sudo inside nono" {
  _fake_nono
  printf '#!/bin/zsh\necho "sudo=$OROSHI_CLAUDE_SUDO" >> "$BATS_TMP_DIR/calls.txt"\n' > "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"
  chmod +x "$BATS_TMP_DIR/oroshi/node_modules/.bin/claude"

  bats_run_zsh "claude"

  [[ "$(cat "$BATS_TMP_DIR/calls.txt")" == "sudo=0" ]]
}
