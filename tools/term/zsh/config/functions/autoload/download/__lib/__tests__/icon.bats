bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/icon.zsh'"
}

@test "returns a distinct icon for each state" {
  local states=(queued running 'done' failed cancelled ended unreachable)
  local seen=()
  local state
  for state in "${states[@]}"; do
    bats_run_zsh "$sourcePrefix && __dlIconState $state"
    [[ "$status" -eq 0 ]]
    local icon="$(bats_strip_ansi "$output")"
    [[ "$icon" != "" ]]
    [[ "$icon" != "$state" ]]
    [[ " ${seen[*]} " != *" $icon "* ]]
    seen+=("$icon")
  done
}

@test "returns a distinct icon for each known Engine" {
  local engines=(wget scribd youtube anyflip)
  local seen=()
  local engine
  for engine in "${engines[@]}"; do
    bats_run_zsh "$sourcePrefix && __dlIconEngine $engine"
    [[ "$status" -eq 0 ]]
    [[ "$output" != "" ]]
    [[ "$output" != "$engine" ]]
    [[ " ${seen[*]} " != *" $output "* ]]
    seen+=("$output")
  done
}

@test "falls back to the Engine name when the Engine has no icon" {
  bats_run_zsh "$sourcePrefix && __dlIconEngine mystery"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "mystery" ]]
}

@test "returns the NAS icon for hylea, and a blank for any other Host" {
  bats_run_zsh "$sourcePrefix && __dlIconHost hylea"
  local nasIcon="$(bats_strip_ansi "$output")"
  [[ "$nasIcon" != "" && "$nasIcon" != "hylea" && "$nasIcon" != " " ]]

  bats_run_zsh "$sourcePrefix && __dlIconHost local"
  [[ "$(bats_strip_ansi "$output")" == " " ]]
}
