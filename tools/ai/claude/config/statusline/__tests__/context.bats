bats_load_library 'helper'

setup() {
  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/context.zsh"

  context-badge() { [[ "$1" == "/some/dir" ]] && echo "BADGE"; }
  bats_mock context-badge
}

# Source the segment, call it with the given directory and print the REPLY
# Usage: context_segment [currentDir]
context_segment() {
  bats_run_zsh "source '$SEGMENT'; getContextSegment '${1:-/other/dir}'; print -r -- \$REPLY"
}

@test "writes the context badge when the directory belongs to a project" {
  context_segment /some/dir
  [[ "$status" -eq 0 ]]
  [[ "$output" == "BADGE" ]]
}

@test "writes nothing when the directory has no badge" {
  context_segment /other/dir
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}
