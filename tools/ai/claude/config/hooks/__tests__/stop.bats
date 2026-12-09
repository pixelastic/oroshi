bats_load_library 'helper'

setup() {
  bats_tmp_dir
  STOP_HOOK="$BATS_TEST_DIRNAME/../stop"
  kitty-notify() { printf '%s' "$*" > "$BATS_TMP_DIR/kitty-notify-args"; }
  # No ralph session by default: the real mode would depend on the plan of the checkout
  ralph-mode() { :; }
  bats_mock kitty-notify ralph-mode
}

# Run the stop hook with a given env var value and stdin JSON
run_stop() {
  local stdinJson="$1"
  bats_run_zsh "$STOP_HOOK" <<< "$stdinJson"
}

# Create a minimal transcript with a user message N seconds ago
make_transcript() {
  local path="$1"
  local secsAgo="${2:-60}"
  local ts="$(date -d "${secsAgo} seconds ago" --utc +%Y-%m-%dT%H:%M:%SZ)"
  echo '{"type":"user","timestamp":"'"$ts"'"}' > "$path"
}

@test "calls kitty-notify --sound claude-stop.mp3 for slow responses" {
  local transcriptPath="$BATS_TMP_DIR/session.jsonl"
  make_transcript "$transcriptPath" 60
  export OROSHI_CLAUDE_STOP_SOUND="auto"

  run_stop "{\"transcript_path\":\"$transcriptPath\"}"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound claude-stop.mp3" ]]
}

@test "calls kitty-notify --sound claude-stop-fast.mp3 for fast responses" {
  local transcriptPath="$BATS_TMP_DIR/session.jsonl"
  make_transcript "$transcriptPath" 1
  export OROSHI_CLAUDE_STOP_SOUND="auto"

  run_stop "{\"transcript_path\":\"$transcriptPath\"}"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound claude-stop-fast.mp3" ]]
}

@test "calls kitty-notify --sound with custom sound when OROSHI_CLAUDE_STOP_SOUND is a custom value" {
  local transcriptPath="$BATS_TMP_DIR/session.jsonl"
  make_transcript "$transcriptPath"
  export OROSHI_CLAUDE_STOP_SOUND="my-custom.mp3"

  run_stop "{\"transcript_path\":\"$transcriptPath\"}"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound my-custom.mp3" ]]
}

@test "calls kitty-notify --sound no when OROSHI_CLAUDE_STOP_SOUND is no" {
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "calls kitty-notify --sound no when OROSHI_CLAUDE_STOP_SOUND is empty" {
  export OROSHI_CLAUDE_STOP_SOUND=""

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "does not notify when a subagent background task is running" {
  export OROSHI_CLAUDE_STOP_SOUND="auto"

  run_stop '{"background_tasks":[{"type":"subagent","status":"running"}]}'

  [[ ! -f "$BATS_TMP_DIR/kitty-notify-args" ]]
}

@test "exits 0 when a subagent background task is running" {
  export OROSHI_CLAUDE_STOP_SOUND="auto"

  run_stop '{"background_tasks":[{"type":"subagent","status":"running"}]}'

  [[ "$status" -eq 0 ]]
}

@test "notifies when only a shell background task is running" {
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"background_tasks":[{"type":"shell","status":"running"}]}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "notifies when background_tasks is empty" {
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"background_tasks":[]}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "notifies when background_tasks is absent" {
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "auto: handles escaped newlines in last_assistant_message" {
  local transcriptPath="$BATS_TMP_DIR/session.jsonl"
  make_transcript "$transcriptPath" 1
  export OROSHI_CLAUDE_STOP_SOUND="auto"

  run_stop "{\"transcript_path\":\"$transcriptPath\",\"last_assistant_message\":\"line1\\nline2\"}"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound claude-stop-fast.mp3" ]]
}

@test "does not notify when the ralph session mode is auto" {
  ralph-mode() { printf 'auto\n'; }
  bats_mock ralph-mode
  export OROSHI_CLAUDE_STOP_SOUND="auto"

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/kitty-notify-args" ]]
}

@test "notifies when the ralph session mode is single" {
  ralph-mode() { printf 'single\n'; }
  bats_mock ralph-mode
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "notifies when no ralph session runs" {
  ralph-mode() { :; }
  bats_mock ralph-mode
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "notifies when ralph-mode fails outside a plan" {
  ralph-mode() { return 1; }
  bats_mock ralph-mode
  export OROSHI_CLAUDE_STOP_SOUND="no"

  run_stop '{"transcript_path":"/some/path.jsonl"}'

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/kitty-notify-args")" = "--sound no" ]]
}

@test "saves the flagged background tasks into the session statusline/state.json" {
  export OROSHI_CLAUDE_STOP_SOUND="no"
  bats_mock_env OROSHI_FOLDER_CACHE "$BATS_TMP_DIR/cache"

  run_stop '{"session_id":"abc-123","background_tasks":[{"id":"b1","type":"shell","status":"running","description":"[bg:toolu_1] Build"}]}'

  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.shells[0].id' "$BATS_TMP_DIR/cache/claude/sessions/abc-123/statusline/state.json")" = "b1" ]]
}
