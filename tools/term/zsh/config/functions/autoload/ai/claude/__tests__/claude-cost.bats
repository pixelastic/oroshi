bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fake projects folder and fake state folder, never the real ones
  export CLAUDE_PROJECTS_DIR="$BATS_TMP_DIR/projects"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"
  MONTH="$(date --utc +%Y-%m)"
  OPENING="${MONTH}-01T00:00:05.000Z"

  # Session abc-123 opens this month: 2 duplicated chunks, 1 subagent message
  local sessionDirectory="$CLAUDE_PROJECTS_DIR/-home-tim-project"
  mkdir -p "$sessionDirectory/abc-123/subagents"
  jo type=user timestamp="$OPENING" >"$sessionDirectory/abc-123.jsonl"
  assistant m1 claude-sonnet-5-5 5 >>"$sessionDirectory/abc-123.jsonl"
  assistant m1 claude-sonnet-5-5 1000000 >>"$sessionDirectory/abc-123.jsonl"
  assistant m2 claude-haiku-4-5 1000000 >"$sessionDirectory/abc-123/subagents/agent-1.jsonl"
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

# Make the debounce expire, so the next --sync computes
expire_debounce() {
  rm --force "$CLAUDE_COST_DIR/state.json"
}

# Print the only session file of the fake state folder
session_file() {
  fd --type file --glob '*abc-123.json' "$CLAUDE_COST_DIR/sessions"
}

# Replace the tokens stored in the session file by tokens worth $999, to tell a recomputation from a skip
poison_session_cost() {
  local file="$(session_file)"
  jq '.cost = 999 | .models = {"claude-sonnet-5-5": {output: 99900000}}' "$file" >"$file.tmp" && mv "$file.tmp" "$file"
}

@test "--sync skips a session whose transcript did not change" {
  bats_run_zsh "claude-cost --sync"
  poison_session_cost
  expire_debounce
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "999" ]]
}

@test "--sync recomputes a session whose transcript is newer" {
  bats_run_zsh "claude-cost --sync"
  poison_session_cost
  assistant m3 claude-sonnet-5-5 1000000 >>"$CLAUDE_PROJECTS_DIR/-home-tim-project/abc-123.jsonl"
  expire_debounce
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "25" ]]
}

@test "--sync recomputes a session whose subagent transcript is newer" {
  bats_run_zsh "claude-cost --sync"
  poison_session_cost
  assistant m3 claude-haiku-4-5 1000000 >>"$CLAUDE_PROJECTS_DIR/-home-tim-project/abc-123/subagents/agent-1.jsonl"
  expire_debounce
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "20" ]]
}

@test "--sync computes a new session without a file" {
  bats_run_zsh "claude-cost --sync"
  local sessionDirectory="$CLAUDE_PROJECTS_DIR/-home-tim-project"
  jo type=user timestamp="$OPENING" >"$sessionDirectory/def-456.jsonl"
  assistant m5 claude-sonnet-5-5 1000000 >>"$sessionDirectory/def-456.jsonl"
  expire_debounce
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "25" ]]
  [[ "$(fd --type file . "$CLAUDE_COST_DIR/sessions" | wc --lines)" -eq 2 ]]
}

@test "ten rapid --sync calls run one synchronization" {
  bats_run_zsh "claude-cost --sync"
  local lastSyncAt="$(jq --raw-output .lastSyncAt "$CLAUDE_COST_DIR/state.json")"
  assistant m3 claude-sonnet-5-5 1000000 >>"$CLAUDE_PROJECTS_DIR/-home-tim-project/abc-123.jsonl"
  bats_run_zsh "for i in {1..9}; do claude-cost --sync >/dev/null; done; claude-cost"
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
  [[ "$(jq --raw-output .lastSyncAt "$CLAUDE_COST_DIR/state.json")" == "$lastSyncAt" ]]
}

@test "--sync within 60 seconds of lastSyncAt touches no file" {
  mkdir -p "$CLAUDE_COST_DIR"
  jo lastSyncAt="$(date --utc +%s)" lastSyncDurationMs=5 >"$CLAUDE_COST_DIR/state.json"
  local stateBefore="$(<"$CLAUDE_COST_DIR/state.json")"
  bats_run_zsh "claude-cost --sync"
  [[ ! -d "$CLAUDE_COST_DIR/sessions" ]]
  [[ ! -f "$CLAUDE_COST_DIR/$MONTH.json" ]]
  [[ "$(<"$CLAUDE_COST_DIR/state.json")" == "$stateBefore" ]]
}

@test "--sync within 60 seconds still prints the existing month file" {
  bats_run_zsh "claude-cost --sync"
  bats_run_zsh "claude-cost --sync"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
}

@test "--sync synchronizes when lastSyncAt is 61 seconds old" {
  mkdir -p "$CLAUDE_COST_DIR"
  jo lastSyncAt="$(($(date --utc +%s) - 61))" lastSyncDurationMs=5 >"$CLAUDE_COST_DIR/state.json"
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
}

@test "--sync exits at once while another process holds the lock" {
  mkdir -p "$CLAUDE_COST_DIR"
  touch "$CLAUDE_COST_DIR/sync.lock"
  zsh -c 'zmodload zsh/system; zsystem flock -f fd "$1" && print locked >"$2" && sleep 5' _ "$CLAUDE_COST_DIR/sync.lock" "$BATS_TMP_DIR/held" &
  local holder=$!

  # The holder reports once it has the lock
  local attempts=0
  until [[ -s "$BATS_TMP_DIR/held" || $attempts -ge 100 ]]; do
    sleep 0.05
    attempts=$((attempts + 1))
  done
  [[ -s "$BATS_TMP_DIR/held" ]]

  local start="$EPOCHREALTIME"
  bats_run_zsh "claude-cost --sync"
  local elapsed="$(bc <<<"$EPOCHREALTIME - $start")"
  kill "$holder"

  [[ "$(bc <<<"$elapsed < 3")" == "1" ]]
  [[ ! -d "$CLAUDE_COST_DIR/sessions" ]]
  [[ ! -f "$CLAUDE_COST_DIR/state.json" ]]
}

@test "--sync writes lastSyncAt and a positive lastSyncDurationMs" {
  local before="$(date --utc +%s)"
  bats_run_zsh "claude-cost --sync"
  local state="$CLAUDE_COST_DIR/state.json"
  [[ "$(jq '.lastSyncAt >= '"$before"' and .lastSyncAt <= '"$(($(date --utc +%s) + 1))" "$state")" == "true" ]]
  [[ "$(jq '.lastSyncDurationMs > 0' "$state")" == "true" ]]
}

@test "concurrent --sync calls leave valid files" {
  bats_run_zsh "for i in {1..5}; do claude-cost --sync >/dev/null & done; wait; claude-cost"
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
  fd --type file --extension json . "$CLAUDE_COST_DIR" --exec jq empty
  [[ "$(fd --type file --glob '*.tmp' . "$CLAUDE_COST_DIR")" == "" ]]
}

@test "--rebuild rewrites a session file whose transcript did not change" {
  bats_run_zsh "claude-cost --sync"
  poison_session_cost
  bats_run_zsh "claude-cost --rebuild"
  [[ "$(jq --raw-output .cost "$(session_file)")" == "15" ]]
}

@test "--rebuild ignores a recent lastSyncAt" {
  mkdir -p "$CLAUDE_COST_DIR"
  jo lastSyncAt="$(date --utc +%s)" lastSyncDurationMs=5 >"$CLAUDE_COST_DIR/state.json"
  bats_run_zsh "claude-cost --rebuild"
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/$MONTH.json")" == "15" ]]
}

@test "--rebuild prints the month JSON" {
  bats_run_zsh "claude-cost --rebuild"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'keys' <<<"$output")" == '["dayOfMonth","dynamicLimit","perDay","total","unknownModels"]' ]]
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
}

@test "--rebuild rewrites the frozen previous month file" {
  local previousMonth="$(date --utc --date="${MONTH}-01 -1 month" +%Y-%m)"
  mkdir -p "$CLAUDE_COST_DIR"
  jo total=999 perDay=33 dayOfMonth=30 dynamicLimit=0 unknownModels="$(jo -a)" >"$CLAUDE_COST_DIR/$previousMonth.json"
  bats_run_zsh "claude-cost --rebuild"
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/$previousMonth.json")" == "0" ]]
}

@test "--rebuild rewrites the session files of transcripts older than the month" {
  local oldDir="$CLAUDE_PROJECTS_DIR/-home-tim-project"
  jo type=user timestamp=2020-01-01T00:00:00.000Z >"$oldDir/old-1.jsonl"
  assistant m9 claude-sonnet-5-5 1000000 >>"$oldDir/old-1.jsonl"
  touch --date=2020-01-01T00:00:00Z "$oldDir/old-1.jsonl"
  bats_run_zsh "claude-cost --rebuild"
  [[ "$(fd --type file --glob '*old-1.json' "$CLAUDE_COST_DIR/sessions/2020" | wc --lines)" -eq 1 ]]
}

@test "--sync creates the previous and current month files from an absent state folder" {
  local previousMonth="$(date --utc --date="${MONTH}-01 -1 month" +%Y-%m)"
  [[ ! -d "$CLAUDE_COST_DIR" ]]
  bats_run_zsh "claude-cost --sync"
  [[ -f "$CLAUDE_COST_DIR/$MONTH.json" ]]
  [[ -f "$CLAUDE_COST_DIR/$previousMonth.json" ]]
}

@test "--sync keeps counting a session whose transcript was purged" {
  bats_run_zsh "claude-cost --sync"
  rm --recursive --force "${CLAUDE_PROJECTS_DIR:?}"/*
  expire_debounce
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
  [[ "$(fd --type file . "$CLAUDE_COST_DIR/sessions" | wc --lines)" -eq 1 ]]
}

@test "--sync reprices the stored tokens without any transcript" {
  bats_run_zsh "claude-cost --sync"
  rm --recursive --force "${CLAUDE_PROJECTS_DIR:?}"/*
  poison_session_cost
  expire_debounce
  bats_run_zsh "claude-cost --sync"
  [[ "$(jq --raw-output .total <<<"$output")" == "999" ]]
}

@test "--sync with --rebuild runs the rebuild only" {
  bats_run_zsh "claude-cost --sync --rebuild"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output .total <<<"$output")" == "15" ]]
}
