bats_load_library 'helper'

setup() {
  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/subagent.zsh"
}

@test "returns the single marker character the subagent-status mod replaces" {
  bats_run_zsh "source '$SEGMENT'; getSubagentSegment; print -rn -- \$REPLY"

  [[ "$status" -eq 0 ]]
  [[ "$output" == $'\u2042' ]]
}
