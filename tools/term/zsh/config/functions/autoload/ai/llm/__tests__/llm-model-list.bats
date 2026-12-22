bats_load_library 'helper'

# Print the 256-color escape sequence of a color key of the theme
color_sequence() {
  local code="$(grep --only-matching --perl-regexp "^COLORS\[$1\]=\K\d+" "$THEMING_DIR/colors.zsh")"
  printf '\e[38;5;%sm' "$code"
}

# Print the icon of an icon key of the theme
icon() {
  grep --only-matching --perl-regexp "^ICONS\[$1\]=\"\K[^\"]+" "$THEMING_DIR/icons.zsh"
}

setup() {
  bats_tmp_dir
  THEMING_DIR="$OROSHI_ROOT/tools/term/zsh/config/theming/dist"
  # Stub the raw list to print canned lines:
  # alias▮provider▮protocol▮model▮vendor▮price▮quality▮speed▮reliability▮stale
  llm-model-list-raw() {
    echo "large▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic▮0.0013▮4▮4.2"
    echo "groq/gpt-oss-120b▮groq▮openai▮openai/gpt-oss-120b▮openai▮0.2353▮4▮38.5"
    echo "groq/gemma▮groq▮openai▮gemma-3-27b▮google▮0.05▮2▮90"
    echo "groq/mystery▮groq▮openai▮mystery-1▮acme▮▮▮"
  }
  bats_mock llm-model-list-raw
}

@test "shows one row per model, sorted by name regardless of case" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 4 ]]
  [[ "${lines[0]}" == *"claude-sonnet-5-5"* ]]
  [[ "${lines[1]}" == *"gemma-3-27b"* ]]
  [[ "${lines[2]}" == *"gpt-oss-120b"* ]]
  [[ "${lines[3]}" == *"mystery-1"* ]]
}

@test "shows the provider icon, the model name, then the vendor icon and name before the aliases" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ ^$(icon llm-provider-anthropic)\ +claude-sonnet-5-5\ +.*$(icon llm-vendor-anthropic)\ anthropic ]]
  [[ "${lines[2]}" =~ ^$(icon llm-provider-groq)\ +gpt-oss-120b\ +.*$(icon llm-vendor-openai)\ openai ]]
  [[ "${lines[2]}" =~ $(icon llm-metric-speed)\ 38\.5s\ +$(icon llm-vendor-openai)\ openai\ +groq/ ]]
  [[ "${lines[2]}" != *"openai/"* ]]
}

@test "shows the price of one pass with 4 decimals" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ $(icon llm-metric-price-input)\ +0\.0013 ]]
  [[ "${lines[2]}" =~ $(icon llm-metric-price-input)\ +0\.2353 ]]
}

@test "shows no static price column" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" != *"$(icon llm-metric-price-output)"* ]]
}

@test "right-aligns the prices" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  # The decimal point sits in the same column on every row
  local cutOffs=()
  local line
  for line in "${lines[@]:0:3}"; do
    local beforePoint="${line%%.*}"
    cutOffs+=("${#beforePoint}")
  done
  [[ "${cutOffs[0]}" -eq "${cutOffs[2]}" ]]
  [[ "${cutOffs[1]}" -eq "${cutOffs[2]}" ]]
}

@test "shows the speed below a minute in seconds with one decimal" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ $(icon llm-metric-speed)\ 4\.2s ]]
  [[ "${lines[2]}" =~ $(icon llm-metric-speed)\ 38\.5s ]]
}

@test "shows the speed above a minute in minutes and whole seconds" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[1]}" =~ $(icon llm-metric-speed)\ 1m30s ]]
}

@test "shows the quality with 2 decimals" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ $(icon llm-metric-quality)\ 4\.00 ]]
  [[ "${lines[1]}" =~ $(icon llm-metric-quality)\ 2\.00 ]]
}

@test "prints n/a for a null value" {
  llm-model-list-raw() {
    echo "groq/free▮groq▮openai▮free-1▮acme▮▮3▮100"
    echo "groq/unscored▮groq▮openai▮unscored-1▮acme▮0.01▮▮"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ free-1\ +.*n\/a\ +.*3.00\ +.*1m40s ]]
  [[ "${lines[1]}" =~ unscored-1\ +.*0\.0100\ +.*n\/a\ +.*n\/a ]]
}

@test "lists the aliases of a model in the last column" {
  llm-model-list-raw() {
    echo "large▮anthropic▮anthropic▮claude-opus-5-5▮anthropic▮0.04▮59▮113"
    echo "anthropic/large▮anthropic▮anthropic▮claude-opus-5-5▮anthropic▮0.04▮59▮113"
    echo "anthropic/claude-sonnet-5-5▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic▮0.02▮55▮147"
  }
  # The table truncates to the terminal width, which defaults to 80 columns
  terminal-width() {
    REPLY=200
    [[ "$1" != "--reply" ]] && echo 200
    return 0
  }
  bats_mock llm-model-list-raw terminal-width
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == *"claude-opus-5-5"*"large, anthropic/large" ]]
  [[ "${lines[1]}" == *"claude-sonnet-5-5"* ]]
  [[ "${lines[1]}" != *"anthropic/claude-sonnet-5-5"* ]]
}

@test "shows a model hosted by two providers on two rows, sorted by provider" {
  llm-model-list-raw() {
    echo "together/openai/gpt-oss-20b▮together▮openai▮openai/gpt-oss-20b▮openai▮0.01▮▮100"
    echo "groq/small▮groq▮openai▮openai/gpt-oss-20b▮openai▮0.02▮▮17"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" == "$(icon llm-provider-groq)"*"gpt-oss-20b"* ]]
  [[ "${lines[1]}" == "$(icon llm-provider-together)"*"gpt-oss-20b"* ]]
}

@test "colors the provider icon by its provider" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[2]}" == "$(color_sequence llm-provider-groq)$(icon llm-provider-groq)"* ]]
}

@test "colors the model and its vendor by the vendor, whichever provider hosts it" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[2]}" == *"$(color_sequence llm-vendor-openai)gpt-oss-120b"* ]]
  [[ "${lines[2]}" == *"$(color_sequence llm-vendor-openai)$(icon llm-vendor-openai) openai"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-vendor-google)gemma-3-27b"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-vendor-google)$(icon llm-vendor-google) google"* ]]
}

@test "gives an unknown vendor the default color and icon" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[3]}" == *"$(color_sequence ai-default)mystery-1"* ]]
  [[ "${lines[3]}" == *"$(color_sequence ai-default)$(icon llm-vendor-default) acme"* ]]
}

@test "colors the price and the speed with their own colors" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-price)$(icon llm-metric-price-input)"*"0.0013"* ]]
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-speed)$(icon llm-metric-speed) 4.2s"* ]]
}

@test "colors the quality from red to green" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮0.29▮1"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.01▮0.3▮1"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.01▮0.49▮1"
    echo "groq/d▮groq▮openai▮d-1▮acme▮0.01▮0.5▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-quality-bad)$(icon llm-metric-quality) 0.29"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-quality-medium)$(icon llm-metric-quality) 0.30"* ]]
  [[ "${lines[2]}" == *"$(color_sequence llm-quality-medium)$(icon llm-metric-quality) 0.49"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-quality-good)$(icon llm-metric-quality) 0.50"* ]]
}

@test "grays out a missing price, quality and speed" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[3]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-price-input)"*"n/a"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-quality) n/a"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-speed) n/a"* ]]
}

@test "sorts by quality, best first, with a missing quality last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮▮1"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.01▮10▮1"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.01▮50▮1"
    echo "groq/d▮groq▮openai▮d-1▮acme▮0.01▮10▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort quality | text-ansi-remove"
  [[ "${lines[0]}" == *"c-1"* ]]
  [[ "${lines[1]}" == *"b-1"* ]]
  [[ "${lines[2]}" == *"d-1"* ]]
  [[ "${lines[3]}" == *"a-1"* ]]
}

@test "sorts by speed, shortest first, with a missing speed last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮1▮"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.01▮1▮100"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.01▮1▮30.25"
    echo "groq/d▮groq▮openai▮d-1▮acme▮0.01▮1▮30.2"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort speed | text-ansi-remove"
  [[ "${lines[0]}" == *"d-1"* ]]
  [[ "${lines[1]}" == *"c-1"* ]]
  [[ "${lines[2]}" == *"b-1"* ]]
  [[ "${lines[3]}" == *"a-1"* ]]
}

@test "sorts by price, cheapest first, on the exact values, with a missing price last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮▮1▮1"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.0000151▮1▮1"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.000015▮1▮1"
    echo "groq/d▮groq▮openai▮d-1▮acme▮0.2▮1▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort price | text-ansi-remove"
  [[ "${lines[0]}" == *"c-1"* ]]
  [[ "${lines[1]}" == *"b-1"* ]]
  [[ "${lines[2]}" == *"d-1"* ]]
  [[ "${lines[3]}" == *"a-1"* ]]
}

@test "asks the raw list for the visible models only, unless --all" {
  llm-model-list-raw() {
    echo "args=$#" >&2
    echo "groq/m1▮groq▮openai▮m1-model▮acme▮0.01▮1▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list 2>&1 >/dev/null"
  [[ "$output" == "args=0" ]]
  bats_run_zsh "llm-model-list --all 2>&1 >/dev/null"
  [[ "$output" == "args=1" ]]
}

@test "fails on a retired sort key" {
  bats_run_zsh "llm-model-list --all --sort price-input"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Unknown sort"* ]]
  bats_run_zsh "llm-model-list --all --sort price-output"
  [[ "$status" -eq 1 ]]
}

@test "fails on an unknown sort" {
  bats_run_zsh "llm-model-list --all --sort size"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Unknown sort"* ]]
  [[ "$output" == *"quality, reliability, speed or price"* ]]
}

@test "fails when no model is configured" {
  llm-model-list-raw() { return 0; }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all"
  [[ "$status" -eq 1 ]]
}

@test "shows a stale price, quality and speed in gray, with a marker" {
  llm-model-list-raw() {
    echo "groq/stale▮groq▮openai▮stale-1▮acme▮0.02▮0.8▮100▮▮true"
    echo "groq/fresh▮groq▮openai▮fresh-1▮acme▮0.02▮0.8▮100▮▮false"
  }
  bats_mock llm-model-list-raw
  # The rows are sorted by name: fresh-1, then stale-1
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-quality-good)$(icon llm-metric-quality) 0.80"* ]]
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-speed)$(icon llm-metric-speed) 1m40s"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-price-input) 0.0200*"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-quality) 0.80*"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-speed) 1m40s*"* ]]
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" != *"*"* ]]
  [[ "${lines[1]}" == *"0.80*"* ]]
}

@test "puts no marker on a missing value, even when stale" {
  llm-model-list-raw() {
    echo "groq/stale▮groq▮openai▮stale-1▮acme▮▮▮▮▮true"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" == *"n/a"* ]]
  [[ "${lines[0]}" != *"*"* ]]
}

@test "shows the reliability as a whole percentage" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮1▮1▮1▮false"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.01▮1▮1▮0.875▮false"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.01▮1▮1▮0▮false"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ $(icon llm-metric-reliability)\ 100% ]]
  [[ "${lines[1]}" =~ $(icon llm-metric-reliability)\ 88% ]]
  [[ "${lines[2]}" =~ $(icon llm-metric-reliability)\ 0% ]]
}

@test "shows the reliability between the quality and the speed" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮0.8▮100▮0.5▮false"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ $(icon llm-metric-quality)\ 0\.80\ +$(icon llm-metric-reliability)\ 50%\ +$(icon llm-metric-speed)\ 1m40s ]]
}

@test "prints n/a in gray for a missing reliability" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮1▮1▮▮false"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-reliability) n/a"* ]]
}

@test "colors the reliability from red to green" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮1▮1▮0.29▮false"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.01▮1▮1▮0.3▮false"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.01▮1▮1▮0.49▮false"
    echo "groq/d▮groq▮openai▮d-1▮acme▮0.01▮1▮1▮0.5▮false"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-quality-bad)$(icon llm-metric-reliability) 29%"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-quality-medium)$(icon llm-metric-reliability) 30%"* ]]
  [[ "${lines[2]}" == *"$(color_sequence llm-quality-medium)$(icon llm-metric-reliability) 49%"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-quality-good)$(icon llm-metric-reliability) 50%"* ]]
}

@test "shows a stale reliability in gray, with a marker" {
  llm-model-list-raw() {
    echo "groq/stale▮groq▮openai▮stale-1▮acme▮0.02▮0.8▮100▮0.9▮true"
    echo "groq/fresh▮groq▮openai▮fresh-1▮acme▮0.02▮0.8▮100▮0.9▮false"
  }
  bats_mock llm-model-list-raw
  # The rows are sorted by name: fresh-1, then stale-1
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-quality-good)$(icon llm-metric-reliability) 90%"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-reliability) 90%*"* ]]
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" != *"*"* ]]
}

@test "sorts by reliability, most reliable first, with a missing reliability last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮0.01▮1▮1▮▮false"
    echo "groq/b▮groq▮openai▮b-1▮acme▮0.01▮1▮1▮0.5▮false"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.01▮1▮1▮1▮false"
    echo "groq/d▮groq▮openai▮d-1▮acme▮0.01▮1▮1▮0.5▮false"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort reliability | text-ansi-remove"
  [[ "${lines[0]}" == *"c-1"* ]]
  [[ "${lines[1]}" == *"b-1"* ]]
  [[ "${lines[2]}" == *"d-1"* ]]
  [[ "${lines[3]}" == *"a-1"* ]]
}

@test "lists reliability among the valid sort keys" {
  bats_run_zsh "llm-model-list --all --sort size"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"quality, reliability, speed or price"* ]]
}
