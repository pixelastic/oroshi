bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export CLAUDE_SESSIONS_DIR="$BATS_TMP_DIR/sessions"

  NBSP=$'\u00a0'
  EN_SPACE=$'\u2002'

  INDEX="${OROSHI_ROOT}/tools/ai/claude/config/statusline/index.zsh"

  # Stub every external helper of main.zsh so the output only depends on the JSON input
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-alert]=1
    COLORS[claude-contextNormal]=8
    COLORS[claude-text]=15
    COLORS[claude-thresholdLow]=7
    COLORS[claude-thresholdMedium]=3
    COLORS[claude-model]=146
    COLORS[claude-mcp]=6
    COLORS[ralph-auto]=226
  }
  context-badge() { echo "BADGE"; }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[ralph-auto]="AUTO"
    ICONS[claude-cache]="CACHE"
    ICONS[claude-cost]="COST"
    ICONS[claude-messages]="MSG"$'\u2002'
    ICONS[claude-tokens]="TOK"$'\u2002'
  }
  plan-directory() { echo ""; }
  plan-badge() { echo ""; }
  ralph-mode() { echo ""; }
  bats_mock colors-load-definitions context-badge icons-load-definitions plan-directory plan-badge ralph-mode
}

@test "renders the statusline from the Claude Code JSON" {
  cat >"${BATS_TMP_DIR}/input.json" <<EOF
{
  "workspace": { "current_dir": "/some/dir" },
  "model": { "display_name": "test" },
  "cost": { "total_cost_usd": 0.05 },
  "context_window": {
    "current_usage": {
      "input_tokens": 51000,
      "output_tokens": 0,
      "cache_creation_input_tokens": 0,
      "cache_read_input_tokens": 0
    },
    "used_percentage": 0
  },
  "session_id": "abc-123"
}
EOF
  bats_run_zsh "${INDEX} < '${BATS_TMP_DIR}/input.json'"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" =~ ^BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0\.05${NBSP}CACHE${NBSP}(${NBSP})+test$ ]]
}

@test "sources the main.zsh of the current OROSHI_ROOT" {
  local fakeRoot="${BATS_TMP_DIR}/oroshi"
  local fakeDir="${fakeRoot}/tools/ai/claude/config/statusline"
  mkdir -p "$fakeDir"
  echo 'print "fake main from $OROSHI_ROOT"' >"${fakeDir}/main.zsh"

  # zshenv resets OROSHI_ROOT in child shells, so override it after startup and source the entry point
  bats_run_zsh "OROSHI_ROOT='${fakeRoot}'; source '${INDEX}'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "fake main from ${fakeRoot}" ]]
}

@test "supports --dry-run" {
  bats_run_zsh "${INDEX} --dry-run"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" =~ ^BADGE${NBSP}MSG${EN_SPACE}0${NBSP}TOK${EN_SPACE}51k${NBSP}COST0${NBSP}CACHE${NBSP}(${NBSP})+Sonnet\ 4\.6$ ]]
}

@test "colors the cache icon from the token count when the cache is cold" {
  cat >"${BATS_TMP_DIR}/input.json" <<JSON
{
  "prompt_cache": { "warm": false },
  "workspace": { "current_dir": "/some/dir" },
  "model": { "display_name": "test" },
  "cost": { "total_cost_usd": 0 },
  "context_window": {
    "current_usage": {
      "input_tokens": 80000,
      "output_tokens": 0,
      "cache_creation_input_tokens": 0,
      "cache_read_input_tokens": 0
    },
    "used_percentage": 0
  },
  "session_id": "abc-123"
}
JSON
  bats_run_zsh "${INDEX} < '${BATS_TMP_DIR}/input.json'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;3m'"CACHE"* ]]
}
