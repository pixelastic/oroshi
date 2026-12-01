bats_load_library 'helper'

setup() {
  bats_tmp_dir

  SEGMENT="${OROSHI_ROOT}/tools/ai/claude/config/statusline/segments/cache.zsh"

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-cache-high]=1
    COLORS[claude-cache-warm]=8
    COLORS[claude-cache-low]=15
    COLORS[claude-cache-medium]=3
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[claude-threshold-cache]="CACHE"
  }
  bats_mock colors-load-definitions icons-load-definitions
}

# Source the segment, call it with the given warm flag and token count and print the REPLY
# Usage: cache_segment <cacheWarm> [totalTokens]
cache_segment() {
  bats_run_zsh "colors-load-definitions; icons-load-definitions; source '$SEGMENT'; getCacheSegment '$1' '$2'; print -r -- \$REPLY"
}

@test "shows the grey icon when the cache is warm, whatever the tokens" {
  cache_segment true 0
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "CACHE" ]]
  [[ "$output" == *$'\e[38;5;8m'* ]]

  cache_segment true 200000
  [[ "$output" == *$'\e[38;5;8m'* ]]
}

@test "shows the grey icon when the cache flag is empty" {
  cache_segment "" 200000
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "CACHE" ]]
  [[ "$output" == *$'\e[38;5;8m'* ]]
}

@test "shows the white icon when the cache is cold and tokens are 74999" {
  cache_segment false 74999
  [[ "$status" -eq 0 ]]
  [[ "$(bats_strip_ansi "$output")" == "CACHE" ]]
  [[ "$output" == *$'\e[38;5;15m'* ]]
}

@test "shows the yellow icon when the cache is cold and tokens are 75000" {
  cache_segment false 75000
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;3m'* ]]
}

@test "shows the yellow icon when the cache is cold and tokens are 112499" {
  cache_segment false 112499
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;3m'* ]]
}

@test "shows the red icon when the cache is cold and tokens are 112500" {
  cache_segment false 112500
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;1m'* ]]
}

@test "shows the red icon when the cache is cold and tokens are above 150000" {
  cache_segment false 200000
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;1m'* ]]
}

@test "shows the white icon when the cache is cold and tokens are empty" {
  cache_segment false ""
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;15m'* ]]
}

@test "shows the white icon when the cache is cold and tokens are not a number" {
  cache_segment false "abc"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e[38;5;15m'* ]]
}
