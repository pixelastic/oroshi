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
  # Stub the raw list to print canned lines
  llm-model-list-raw() {
    echo "large▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic▮3▮15▮4▮60"
    echo "groq/gpt-oss-120b▮groq▮openai▮openai/gpt-oss-120b▮openai▮0.15▮0.6▮4▮500"
    echo "groq/gemma▮groq▮openai▮gemma-3-27b▮google▮0.1▮0.2▮2▮300"
    echo "groq/mystery▮groq▮openai▮mystery-1▮acme▮▮▮▮"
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
  [[ "${lines[2]}" =~ $(icon llm-metric-speed)\ 500\ +$(icon llm-vendor-openai)\ openai\ +groq/ ]]
  [[ "${lines[2]}" != *"openai/"* ]]
}

@test "shows the input price, output price, quality and speed with their icons" {
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ $(icon llm-metric-price-input)\ 3\ +$(icon llm-metric-price-output)\ 15\ +$(icon llm-metric-quality)\ 4\ +$(icon llm-metric-speed)\ 60 ]]
  [[ "${lines[2]}" =~ $(icon llm-metric-price-input)\ 0\.15\ +$(icon llm-metric-price-output)\ 0\.6\ +$(icon llm-metric-quality)\ 4\ +$(icon llm-metric-speed)\ 500 ]]
}

@test "prints n/a for a null value" {
  llm-model-list-raw() {
    echo "groq/free▮groq▮openai▮free-1▮acme▮▮0.5▮3▮100"
    echo "groq/unscored▮groq▮openai▮unscored-1▮acme▮1▮2▮▮"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${lines[0]}" =~ free-1\ +.*n\/a\ +.*0\.5\ +.*3\ +.*100 ]]
  [[ "${lines[1]}" =~ unscored-1\ +.*1\ +.*2\ +.*n\/a\ +.*n\/a ]]
}

@test "lists the aliases of a model in the last column" {
  llm-model-list-raw() {
    echo "large▮anthropic▮anthropic▮claude-opus-5-5▮anthropic▮4▮20▮59▮113"
    echo "anthropic/large▮anthropic▮anthropic▮claude-opus-5-5▮anthropic▮4▮20▮59▮113"
    echo "anthropic/claude-sonnet-5-5▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic▮2▮10▮55▮147"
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
    echo "together/openai/gpt-oss-20b▮together▮openai▮openai/gpt-oss-20b▮openai▮0.05▮0.2▮▮100"
    echo "groq/small▮groq▮openai▮openai/gpt-oss-20b▮openai▮0.05▮0.22▮▮176"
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

@test "colors the prices, quality and speed with their own colors" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-price)$(icon llm-metric-price-input) 3"* ]]
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-price)$(icon llm-metric-price-output) 15"* ]]
  [[ "${lines[0]}" == *"$(color_sequence llm-metric-speed)$(icon llm-metric-speed) 60"* ]]
}

@test "colors the quality from red to green" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮1▮1▮29▮1"
    echo "groq/b▮groq▮openai▮b-1▮acme▮1▮1▮30▮1"
    echo "groq/c▮groq▮openai▮c-1▮acme▮1▮1▮49▮1"
    echo "groq/d▮groq▮openai▮d-1▮acme▮1▮1▮50▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[0]}" == *"$(color_sequence llm-quality-bad)$(icon llm-metric-quality) 29"* ]]
  [[ "${lines[1]}" == *"$(color_sequence llm-quality-medium)$(icon llm-metric-quality) 30"* ]]
  [[ "${lines[2]}" == *"$(color_sequence llm-quality-medium)$(icon llm-metric-quality) 49"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-quality-good)$(icon llm-metric-quality) 50"* ]]
}

@test "grays out a missing price, quality and speed" {
  bats_run_zsh "llm-model-list --all"
  [[ "${lines[3]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-price-input) n/a"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-quality) n/a"* ]]
  [[ "${lines[3]}" == *"$(color_sequence llm-metric-unknown)$(icon llm-metric-speed) n/a"* ]]
}

@test "sorts by quality, best first, with a missing quality last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮1▮1▮▮1"
    echo "groq/b▮groq▮openai▮b-1▮acme▮1▮1▮10▮1"
    echo "groq/c▮groq▮openai▮c-1▮acme▮1▮1▮50▮1"
    echo "groq/d▮groq▮openai▮d-1▮acme▮1▮1▮10▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort quality | text-ansi-remove"
  [[ "${lines[0]}" == *"c-1"* ]]
  [[ "${lines[1]}" == *"b-1"* ]]
  [[ "${lines[2]}" == *"d-1"* ]]
  [[ "${lines[3]}" == *"a-1"* ]]
}

@test "sorts by speed, fastest first, with a missing speed last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮1▮1▮1▮"
    echo "groq/b▮groq▮openai▮b-1▮acme▮1▮1▮1▮100"
    echo "groq/c▮groq▮openai▮c-1▮acme▮1▮1▮1▮300"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort speed | text-ansi-remove"
  [[ "${lines[0]}" == *"c-1"* ]]
  [[ "${lines[1]}" == *"b-1"* ]]
  [[ "${lines[2]}" == *"a-1"* ]]
}

@test "sorts by price, cheapest first, with a missing price last" {
  llm-model-list-raw() {
    echo "groq/a▮groq▮openai▮a-1▮acme▮▮▮1▮1"
    echo "groq/b▮groq▮openai▮b-1▮acme▮2▮1▮1▮1"
    echo "groq/c▮groq▮openai▮c-1▮acme▮0.5▮9▮1▮1"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all --sort price-input | text-ansi-remove"
  [[ "${lines[0]}" == *"c-1"* ]]
  [[ "${lines[1]}" == *"b-1"* ]]
  [[ "${lines[2]}" == *"a-1"* ]]
  bats_run_zsh "llm-model-list --all --sort price-output | text-ansi-remove"
  [[ "${lines[0]}" == *"b-1"* ]]
  [[ "${lines[1]}" == *"c-1"* ]]
  [[ "${lines[2]}" == *"a-1"* ]]
}

@test "keeps only the models in the top 5 of a dimension" {
  llm-model-list-raw() {
    for n in {1..10}; do
      echo "groq/m$n▮groq▮openai▮m$n-model▮acme▮$((11 - n))▮$((11 - n))▮$n▮$n"
    done
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "${#lines[@]}" -eq 5 ]]
  [[ "$output" == *"m6-model"*"m10-model"* || "$output" == *"m10-model"*"m6-model"* ]]
  [[ "$output" != *"m5-model"* ]]
}

@test "keeps the models of the top 5 of any dimension, once" {
  llm-model-list-raw() {
    for n in {1..6}; do
      echo "groq/x$n▮groq▮openai▮x$n-model▮acme▮$((100 + n))▮$((100 + n))▮$((n * 10))▮$n"
    done
    for n in {1..5}; do
      echo "groq/c$n▮groq▮openai▮c$n-model▮acme▮0.$n▮$((50 + n))▮1▮1"
    done
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "${#lines[@]}" -eq 10 ]]
  [[ "$output" == *"x2-model"* ]]
  [[ "$output" == *"c3-model"* ]]
  [[ "$output" != *"x1-model"* ]]
}

@test "keeps the models that tie with the 5th value" {
  llm-model-list-raw() {
    for n in {1..7}; do
      echo "groq/t$n▮groq▮openai▮t$n-model▮acme▮▮▮10▮"
    done
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "${#lines[@]}" -eq 7 ]]
}

@test "never ranks a missing value" {
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "$output" != *"mystery-1"* ]]
}

@test "shows every model with --all" {
  llm-model-list-raw() {
    for n in {1..11}; do
      echo "groq/m$n▮groq▮openai▮m$n-model▮acme▮$((11 - n))▮$((11 - n))▮$n▮$n"
    done
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all | text-ansi-remove"
  [[ "${#lines[@]}" -eq 11 ]]
}

@test "fails on an unknown sort" {
  bats_run_zsh "llm-model-list --all --sort price"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Unknown sort"* ]]
}

@test "fails when no model is configured" {
  llm-model-list-raw() { return 0; }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list --all"
  [[ "$status" -eq 1 ]]
}
