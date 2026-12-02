bats_load_library 'helper'

setup() {
  bats_tmp_dir

  LIB="$(dirname "$BATS_TEST_DIRNAME")/claude-cost-month.zsh"
  export CLAUDE_COST_DIR="$BATS_TMP_DIR/cost"
}

# Add a session file to a month folder
# Usage: add_session <year> <month> <cost>
add_session() {
  local sessionDir="$CLAUDE_COST_DIR/sessions/$1/$2/01"
  mkdir -p "$sessionDir"
  jo cost="$3" >"$sessionDir/$RANDOM-session.json"
}

# Write a month file, with the UTC clock frozen on 2026-12-<day>
# Usage: write_month <month> <day>
write_month() {
  local fakeDate='date() { case "$*" in "--utc +%Y-%m") print 2026-12;; "--utc +%-d") print '"$2"';; *) command date "$@";; esac }'
  bats_run_zsh "$fakeDate; source '$LIB' && __claude-cost-month-write '$1'"
}

@test "perDay is the total divided by the days of the month: 30 for November" {
  add_session 2026 11 300
  write_month 2026-11 5
  [[ "$(jq --raw-output .perDay "$CLAUDE_COST_DIR/2026-11.json")" == "10" ]]
}

@test "perDay is the total divided by the days of the month: 31 for December" {
  add_session 2026 12 310
  write_month 2026-12 5
  [[ "$(jq --raw-output .perDay "$CLAUDE_COST_DIR/2026-12.json")" == "10" ]]
}

@test "the current month file has total, perDay, dayOfMonth and dynamicLimit" {
  add_session 2026 12 62
  write_month 2026-12 5
  [[ "$(jq --compact-output 'keys' "$CLAUDE_COST_DIR/2026-12.json")" == '["dayOfMonth","dynamicLimit","perDay","total"]' ]]
  [[ "$(jq --raw-output .dayOfMonth "$CLAUDE_COST_DIR/2026-12.json")" == "5" ]]
}

@test "dynamicLimit is the previous month perDay times the day of the month" {
  add_session 2026 11 300
  add_session 2026 12 62
  write_month 2026-12 5
  [[ "$(jq --raw-output .dynamicLimit "$CLAUDE_COST_DIR/2026-12.json")" == "50" ]]
}

@test "dynamicLimit changes when the UTC day changes" {
  add_session 2026 11 300
  write_month 2026-12 5
  write_month 2026-12 6
  [[ "$(jq --raw-output .dynamicLimit "$CLAUDE_COST_DIR/2026-12.json")" == "60" ]]
}

@test "dynamicLimit does not change within a day" {
  add_session 2026 11 300
  write_month 2026-12 5
  add_session 2026 12 100
  write_month 2026-12 5
  [[ "$(jq --raw-output .dynamicLimit "$CLAUDE_COST_DIR/2026-12.json")" == "50" ]]
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/2026-12.json")" == "100" ]]
}

@test "builds the missing previous month file from its session files" {
  add_session 2026 11 300
  write_month 2026-12 5
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/2026-11.json")" == "300" ]]
}

@test "a past month file is not rewritten by a later synchronization" {
  add_session 2026 11 300
  write_month 2026-11 5
  add_session 2026 11 100
  write_month 2026-11 6
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/2026-11.json")" == "300" ]]
}

@test "a missing previous month without data produces a file of zeros" {
  write_month 2026-12 5
  [[ "$(jq --compact-output '[.total, .perDay, .dynamicLimit]' "$CLAUDE_COST_DIR/2026-11.json")" == "[0,0,0]" ]]
  [[ "$(jq --raw-output .dynamicLimit "$CLAUDE_COST_DIR/2026-12.json")" == "0" ]]
}

@test "an empty previous month file is not rebuilt by a second run" {
  write_month 2026-12 5
  add_session 2026 11 300
  write_month 2026-12 6
  [[ "$(jq --raw-output .total "$CLAUDE_COST_DIR/2026-11.json")" == "0" ]]
  [[ "$(jq --raw-output .dynamicLimit "$CLAUDE_COST_DIR/2026-12.json")" == "0" ]]
}
