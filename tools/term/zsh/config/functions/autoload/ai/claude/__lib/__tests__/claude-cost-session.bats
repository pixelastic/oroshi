bats_load_library 'helper'

setup() {
  bats_tmp_dir

  LIB="$(dirname "$BATS_TEST_DIRNAME")/claude-cost-session.zsh"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"

  # Fake projects folder: session abc-123 opens on 2026-11-30 at 23:59:59 UTC
  SESSION_FILE="$CLAUDE_COST_DIR/sessions/2026/11/30/2026-11-30T23:59:59.000Z-abc-123.json"
  SESSION_DIR="$BATS_TMP_DIR/projects/-home-tim-project"
  TRANSCRIPT="$SESSION_DIR/abc-123.jsonl"
  mkdir -p "$SESSION_DIR/abc-123/subagents"
  jo type=user timestamp=2026-11-30T23:59:59.000Z >"$TRANSCRIPT"
}

# Print an assistant record with usage
# Usage: assistant <messageId> <model> <output> <cache5m> <cache1h>
assistant() {
  local cacheCreation="$(jo ephemeral_5m_input_tokens="$4" ephemeral_1h_input_tokens="$5")"
  local usage="$(jo input_tokens=1 output_tokens="$3" cache_read_input_tokens=0 cache_creation_input_tokens=$(($4 + $5)) cache_creation="$cacheCreation")"
  jo type=assistant timestamp=2026-12-01T00:00:01.000Z message="$(jo id="$1" model="$2" usage="$usage")"
}

# Write the session file of the fake transcript
write_session() {
  bats_run_zsh "source '$LIB' && __claude-cost-session-write '$TRANSCRIPT'"
}

@test "writes the session file under the UTC date of the first message" {
  assistant m1 claude-sonnet-5-5 5 0 0 >>"$TRANSCRIPT"
  write_session
  [[ "$status" -eq 0 ]]
  [[ -f "$SESSION_FILE" ]]
  [[ "$(jq --raw-output .sessionStartTime "$SESSION_FILE")" == "2026-11-30T23:59:59.000Z" ]]
}

@test "counts a message with repeated chunks once, with the last output count" {
  assistant m1 claude-sonnet-5-5 5 0 0 >>"$TRANSCRIPT"
  assistant m1 claude-sonnet-5-5 50 0 0 >>"$TRANSCRIPT"
  write_session
  local models="$(jq --compact-output .models "$SESSION_FILE")"
  [[ "$models" == '{"claude-sonnet-5-5":{"input":1,"output":50,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}' ]]
}

@test "counts the subagent transcripts of the session" {
  assistant m1 claude-sonnet-5-5 5 0 0 >>"$TRANSCRIPT"
  assistant m2 claude-haiku-4-5-20251001 7 0 0 >"$SESSION_DIR/abc-123/subagents/agent-1.jsonl"
  write_session
  [[ "$(jq --raw-output '.models["claude-haiku-4-5-20251001"].output' "$SESSION_FILE")" == "7" ]]
  [[ "$(jq --raw-output '.models["claude-sonnet-5-5"].output' "$SESSION_FILE")" == "5" ]]
}

@test "puts 5-minute and 1-hour cache writes in their own counters" {
  assistant m1 claude-sonnet-5-5 1 40 0 >>"$TRANSCRIPT"
  assistant m2 claude-sonnet-5-5 1 0 100 >>"$TRANSCRIPT"
  write_session
  [[ "$(jq --raw-output '.models["claude-sonnet-5-5"].cacheWrite5m' "$SESSION_FILE")" == "40" ]]
  [[ "$(jq --raw-output '.models["claude-sonnet-5-5"].cacheWrite1h' "$SESSION_FILE")" == "100" ]]
}

@test "stores the cost computed from the tokens, and a computation time" {
  assistant m1 claude-sonnet-5-5 1000000 0 0 >>"$TRANSCRIPT"
  write_session
  [[ "$(jq --raw-output .cost "$SESSION_FILE")" == "10" ]]
  [[ "$(jq --raw-output .lastCostComputationTime "$SESSION_FILE")" =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}T ]]
}

@test "the synthetic model costs 0" {
  assistant m1 "<synthetic>" 1000000 0 0 >>"$TRANSCRIPT"
  write_session
  [[ "$(jq --raw-output .cost "$SESSION_FILE")" == "0" ]]
}

# Check the freshness of the fake transcript
is_fresh() {
  bats_run_zsh "source '$LIB' && __claude-cost-session-is-fresh '$TRANSCRIPT'"
}

@test "is not fresh without a session file" {
  is_fresh
  [[ "$status" -eq 1 ]]
}

@test "is fresh when no transcript changed since the computation" {
  assistant m1 claude-sonnet-5-5 5 0 0 >>"$TRANSCRIPT"
  write_session
  is_fresh
  [[ "$status" -eq 0 ]]
}

@test "is not fresh when the transcript changed after the computation" {
  write_session
  assistant m1 claude-sonnet-5-5 5 0 0 >>"$TRANSCRIPT"
  is_fresh
  [[ "$status" -eq 1 ]]
}

@test "is not fresh when a subagent transcript changed after the computation" {
  write_session
  assistant m2 claude-haiku-4-5-20251001 7 0 0 >"$SESSION_DIR/abc-123/subagents/agent-1.jsonl"
  is_fresh
  [[ "$status" -eq 1 ]]
}

@test "is not fresh when a message was appended during the computation" {
  assistant m1 claude-sonnet-5-5 5 0 0 >>"$TRANSCRIPT"
  bats_run_zsh "
    source '$LIB'
    functions -c __claude-cost-session-models __claude-cost-session-models-original
    __claude-cost-session-models() {
      __claude-cost-session-models-original \"\$@\"
      jo type=user timestamp=2026-12-01T00:00:02.000Z >>'$TRANSCRIPT'
    }
    __claude-cost-session-write '$TRANSCRIPT'
    __claude-cost-session-is-fresh '$TRANSCRIPT'
  "
  [[ "$status" -eq 1 ]]
}
