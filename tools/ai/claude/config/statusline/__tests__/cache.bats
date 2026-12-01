bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/cache.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-alert]=1
    COLORS[claude-contextNormal]=8
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-cache]="CACHE"
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Source the segment, call it with the given warm flag and print the REPLY
cache_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getCacheSegment '$1'; print -r -- \$REPLY"
}

@test "shows the indicator in the normal color when the cache is warm" {
  cache_segment true
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "CACHE" ]]
  [[ "$output" == *$'\e[38;5;8m'* ]]
}

@test "shows the indicator in the shared alert color when the cache is cold" {
  cache_segment false
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "CACHE" ]]
  [[ "$output" == *$'\e[38;5;1m'* ]]
}

@test "shows the indicator in the normal color when the cache field is missing" {
  cache_segment ""
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "CACHE" ]]
  [[ "$output" == *$'\e[38;5;8m'* ]]
}
