bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Fake projects folder: one session with a streamed message and a sub-agent
  local projectDir="$BATS_TMP_DIR/projects/-home-tim-project"
  mkdir -p "$projectDir/abc-123/subagents"
  local streamed='{"requestId":"r1","message":{"id":"m1","usage":{"input_tokens":1,"output_tokens":2,"cache_read_input_tokens":3000,"cache_creation_input_tokens":4}}}'
  echo "$streamed" > "$projectDir/abc-123.jsonl"
  echo "$streamed" >> "$projectDir/abc-123.jsonl"
  echo '{"requestId":"r2","message":{"id":"m2","usage":{"input_tokens":10,"output_tokens":20,"cache_read_input_tokens":30,"cache_creation_input_tokens":40}}}' > "$projectDir/abc-123/subagents/agent-1.jsonl"
  export CLAUDE_PROJECTS_DIR="$BATS_TMP_DIR/projects"
}

@test "session prints the four deduplicated totals" {
  bats_run_zsh "claude-usage-summary session abc-123"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" = "input: 11" ]]
  [[ "${lines[1]}" = "output: 22" ]]
  [[ "${lines[2]}" = "cacheRead: 3,030" ]]
  [[ "${lines[3]}" = "cacheWrite: 44" ]]
}

@test "session with an unknown uuid fails with an error and no totals" {
  bats_run_zsh "claude-usage-summary session nope 2>&1"
  [[ "$status" -ne 0 ]]
  [[ "$output" = "Unknown session: nope" ]]
}

@test "session without a uuid fails with the usage" {
  bats_run_zsh "claude-usage-summary session 2>&1"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "an unknown scope fails with the usage" {
  bats_run_zsh "claude-usage-summary galaxy abc-123 2>&1"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}
