bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export TRANSCRIPT="$BATS_TMP_DIR/transcript.jsonl"

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/mcp.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[text]=15
    COLORS[claude-mcp]=6
  }

  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-mcp-claude_ai_Slack]="slack"
    ICONS[claude-mcp-algolia-docsearch]="c7"
    ICONS[claude-mcp-claude_ai_Gmail]="gmail"
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Write a deferred_tools_delta transcript entry adding the given tool names
add_tools() {
  local names="$(jo -a "$@")"
  jo type=attachment attachment="$(jo type=deferred_tools_delta addedNames="$names" removedNames="$(jo -a)")" >>"$TRANSCRIPT"
}

# Write a deferred_tools_delta transcript entry removing the given tool names
remove_tools() {
  local names="$(jo -a "$@")"
  jo type=attachment attachment="$(jo type=deferred_tools_delta addedNames="$(jo -a)" removedNames="$names")" >>"$TRANSCRIPT"
}

# Run the segment on the given transcript and print REPLY
run_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getMcpSegment $1; print -rn -- \$REPLY"
}

@test "shows a server with an alias under its alias, colored with the claude-mcp color" {
  add_tools mcp__claude_ai_Slack__slack_read_channel

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[38;5;6mslack\e[0m' ]]
}

@test "shows a server without an alias under its raw name" {
  add_tools mcp__some_server__some_tool

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\e[38;5;6msome_server\e[0m' ]]
}

@test "joins several connected servers with spaces" {
  add_tools mcp__claude_ai_Slack__slack_read_channel mcp__algolia-docsearch__query-docs mcp__some_server__some_tool

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "slack c7 some_server" ]]
}

@test "shows each server once, in order of first appearance" {
  add_tools mcp__claude_ai_Slack__slack_read_channel mcp__algolia-docsearch__query-docs
  add_tools mcp__claude_ai_Slack__slack_read_thread

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "slack c7" ]]
}

@test "shows a server that has authentication tools next to a real tool" {
  add_tools mcp__algolia-docsearch__authenticate mcp__algolia-docsearch__query-docs

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "c7" ]]
}

@test "hides a server that has only authentication tools" {
  add_tools mcp__claude_ai_Gmail__authenticate mcp__claude_ai_Gmail__complete_authentication

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "ignores tools that do not belong to an MCP server" {
  add_tools Bash Read

  run_segment "$TRANSCRIPT"
  [[ "$output" == "" ]]
}

@test "ignores transcript lines that are not deferred_tools_delta entries" {
  echo '{"type":"user","message":"mcp__claude_ai_Slack__slack_read_channel"}' >"$TRANSCRIPT"

  run_segment "$TRANSCRIPT"
  [[ "$output" == "" ]]
}

@test "shows a server added in a later entry" {
  add_tools mcp__claude_ai_Slack__slack_read_channel
  add_tools mcp__algolia-docsearch__query-docs

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "slack c7" ]]
}

@test "drops a server whose tools are all removed" {
  add_tools mcp__claude_ai_Slack__slack_read_channel mcp__algolia-docsearch__query-docs
  remove_tools mcp__claude_ai_Slack__slack_read_channel

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "c7" ]]
}

@test "keeps a server that still has a tool after a partial removal" {
  add_tools mcp__claude_ai_Slack__slack_read_channel mcp__claude_ai_Slack__slack_read_thread
  remove_tools mcp__claude_ai_Slack__slack_read_channel

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "slack" ]]
}

@test "shows a server that was removed then added again" {
  add_tools mcp__claude_ai_Slack__slack_read_channel
  remove_tools mcp__claude_ai_Slack__slack_read_channel
  add_tools mcp__claude_ai_Slack__slack_read_channel

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "slack" ]]
}

@test "shows a server that swaps authentication tools for real tools" {
  add_tools mcp__claude_ai_Gmail__authenticate mcp__claude_ai_Gmail__complete_authentication
  remove_tools mcp__claude_ai_Gmail__authenticate mcp__claude_ai_Gmail__complete_authentication
  add_tools mcp__claude_ai_Gmail__search_threads

  run_segment "$TRANSCRIPT"
  [[ "$(bats_strip_ansi "$output")" == "gmail" ]]
}

@test "shows the servers of a real transcript excerpt" {
  run_segment "$BATS_TEST_DIRNAME/fixtures/transcript-excerpt.jsonl"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "claude_ai_Claude_Docs" ]]
}

@test "still shows the valid servers when a line is not valid JSON" {
  add_tools mcp__claude_ai_Slack__slack_read_channel
  echo 'deferred_tools_delta {not json' >>"$TRANSCRIPT"
  add_tools mcp__algolia-docsearch__query-docs

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "slack c7" ]]
}

@test "renders nothing and no error when every line is not valid JSON" {
  echo 'deferred_tools_delta {not json' >"$TRANSCRIPT"

  run_segment "$TRANSCRIPT 2>&1"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "still shows the valid servers and no error when a line is valid JSON but not an entry object" {
  add_tools mcp__claude_ai_Slack__slack_read_channel
  echo '"deferred_tools_delta"' >>"$TRANSCRIPT"
  echo '{"attachment":"deferred_tools_delta"}' >>"$TRANSCRIPT"

  run_segment "$TRANSCRIPT 2>&1"
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "slack" ]]
}

@test "renders nothing for an empty transcript" {
  : >"$TRANSCRIPT"

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing and no error when the transcript is missing" {
  run_segment "$BATS_TMP_DIR/missing.jsonl 2>&1"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing and no error when the transcript path is empty" {
  run_segment "'' 2>&1"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "renders nothing and no error when the transcript is unreadable" {
  add_tools mcp__claude_ai_Slack__slack_read_channel
  chmod 000 "$TRANSCRIPT"

  run_segment "$TRANSCRIPT 2>&1"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "never reads ~/.claude.json" {
  add_tools mcp__algolia-docsearch__query-docs
  jq() {
    [[ "${*[-1]}" == *".claude.json" ]] && echo "$*" >>"$BATS_TMP_DIR/claude-json-reads"
    command jq "$@"
  }
  bats_mock jq

  run_segment "$TRANSCRIPT"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/claude-json-reads" ]]
}

# Run the segment with a maximum width and print REPLY without colors
# Usage: run_fitted_segment <maxWidth>
run_fitted_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getMcpSegment $TRANSCRIPT $1; setopt extended_glob; print -rn -- \${REPLY//\$'\e'\\[[0-9;]#m/}"
}

@test "keeps every server when the list fits the maximum width" {
  add_tools mcp__alpha__tool mcp__bravo__tool mcp__charlie__tool

  run_fitted_segment 19
  [[ "$output" == "alpha bravo charlie" ]]
}

@test "cuts between two names and ends with an ellipsis when the list is too wide" {
  add_tools mcp__alpha__tool mcp__bravo__tool mcp__charlie__tool

  run_fitted_segment 13
  [[ "$output" == "alpha bravo …" ]]

  run_fitted_segment 12
  [[ "$output" == "alpha …" ]]
}

@test "shows only the ellipsis when no name fits, nothing when even it does not" {
  add_tools mcp__alpha__tool

  run_fitted_segment 4
  [[ "$output" == "…" ]]

  run_fitted_segment 0
  [[ "$output" == "" ]]
}

@test "counts a nerd font glyph as two columns" {
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-mcp-alpha]=$'\uf02d'
  }
  bats_mock icons-load-definitions
  add_tools mcp__alpha__tool mcp__bravo__tool

  run_fitted_segment 7
  [[ "$output" == $'\uf02d …' ]]
}
