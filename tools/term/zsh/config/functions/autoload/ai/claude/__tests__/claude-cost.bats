bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fake projects folder and fake state folder, never the real ones
  export CLAUDE_PROJECTS_DIR="$BATS_TMP_DIR/projects"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"
  MONTH="$(date --utc +%Y-%m)"
  OPENING="${MONTH}-01T00:00:05.000Z"

  # Session abc-123 opens this month: 2 duplicated chunks, 1 subagent message
  local sessionDir="$CLAUDE_PROJECTS_DIR/-home-tim-project"
  mkdir -p "$sessionDir/abc-123/subagents"
  jo type=user timestamp="$OPENING" >"$sessionDir/abc-123.jsonl"
  assistant m1 claude-sonnet-5-5 5 >>"$sessionDir/abc-123.jsonl"
  assistant m1 claude-sonnet-5-5 1000000 >>"$sessionDir/abc-123.jsonl"
  assistant m2 claude-haiku-4-5 1000000 >"$sessionDir/abc-123/subagents/agent-1.jsonl"
}

# Print an assistant record with only input and output tokens
# Usage: assistant <messageId> <model> <output>
assistant() {
  local usage="$(jo input_tokens=0 output_tokens="$3" cache_read_input_tokens=0 cache_creation_input_tokens=0)"
  jo type=assistant timestamp="$OPENING" message="$(jo id="$1" model="$2" usage="$usage")"
}

@test "--sync prints the month total: the sum of the session costs" {
  bats_run_zsh "claude-cost --sync"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
}

@test "--sync writes the session file and the month file" {
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/$MONTH.json")" == "15" ]]
  [[ "$(fd --type file . "$CLAUDE_COST_DIR/sessions" | wc --lines)" -eq 1 ]]
}

@test "--sync ignores a session that opened in a previous month" {
  local oldDir="$CLAUDE_PROJECTS_DIR/-home-tim-project"
  jo type=user timestamp=2020-01-01T00:00:00.000Z >"$oldDir/old-1.jsonl"
  assistant m9 claude-sonnet-5-5 1000000 >>"$oldDir/old-1.jsonl"
  touch --date=2020-01-01T00:00:00Z "$oldDir/old-1.jsonl"
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
}

@test "no option prints the existing month file and writes nothing" {
  mkdir -p "$CLAUDE_COST_DIR"
  echo '{"total":42}' >"$CLAUDE_COST_DIR/$MONTH.json"
  bats_run_zsh "claude-cost"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output .total <<<"$output")" == "42" ]]
  [[ ! -d "$CLAUDE_COST_DIR/sessions" ]]
}

@test "--sync prints perDay, dayOfMonth and dynamicLimit" {
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --compact-output 'keys' <<<"$output")" == '["dayOfMonth","dynamicLimit","perDay","total","unknownModels"]' ]]
}

@test "--sync rebuilds the missing previous month from the transcripts" {
  local previousMonth="$(date --utc --date="${MONTH}-01 -1 month" +%Y-%m)"
  local previousDays="$(date --utc --date="${MONTH}-01 -1 day" +%-d)"
  local oldDir="$CLAUDE_PROJECTS_DIR/-home-tim-project"
  jo type=user timestamp="${previousMonth}-02T00:00:00.000Z" >"$oldDir/old-1.jsonl"
  assistant m9 claude-sonnet-5-5 1000000 >>"$oldDir/old-1.jsonl"
  touch --date="${previousMonth}-02T00:00:00Z" "$oldDir/old-1.jsonl"
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/$previousMonth.json")" == "10" ]]
  [[ "$(jq --raw-output .perDay "$CLAUDE_COST_DIR/$previousMonth.json")" == "$(jq --null-input "10 / $previousDays | . * 10000 | round / 10000")" ]]
}

@test "--sync writes an empty previous month file when no transcript exists for it" {
  local previousMonth="$(date --utc --date="${MONTH}-01 -1 month" +%Y-%m)"
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --compact-output '[.total, .perDay, .dynamicLimit]' "$CLAUDE_COST_DIR/$previousMonth.json")" == "[0,0,0]" ]]
}
