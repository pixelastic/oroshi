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
    echo "large▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic"
    echo "groq/gpt-oss-120b▮groq▮openai▮openai/gpt-oss-120b▮openai"
    echo "groq/gemma▮groq▮openai▮gemma-3-27b▮google"
    echo "groq/mystery▮groq▮openai▮mystery-1▮acme"
  }
  bats_mock llm-model-list-raw
}

@test "shows one row per alias, with the icon, the alias and the model" {
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${lines[0]}" == "$(icon llm-provider-global)  large"*"claude-sonnet-5-5" ]]
  [[ "${lines[1]}" == "$(icon llm-provider-groq)  groq/gpt-oss-120b"*"gpt-oss-120b" ]]
}

@test "separates the groups with a blank line" {
  llm-model-list-raw() {
    echo "small▮groq▮openai▮openai/gpt-oss-20b▮openai"
    echo "anthropic/haiku▮anthropic▮anthropic▮claude-haiku-5-5▮anthropic"
    echo "anthropic/sonnet▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic"
    echo "groq/gemma▮groq▮openai▮gemma-3-27b▮google"
  }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list | text-ansi-remove"
  # bats drops blank lines from $lines, so check $output
  [[ "$output" == *"small"*$'\n\n'*"anthropic/haiku"*$'\n'*"anthropic/sonnet"*$'\n\n'*"groq/gemma"* ]]
}

@test "does not show the name of the provider" {
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "${lines[0]}" != *"anthropic"* ]]
}

@test "colors the icon by its provider" {
  bats_run_zsh "llm-model-list"
  [[ "${lines[1]}" == "$(color_sequence llm-provider-groq)$(icon llm-provider-groq)"* ]]
}

@test "gives a global alias the global icon and color, not its provider's" {
  bats_run_zsh "llm-model-list"
  [[ "${lines[0]}" == "$(color_sequence llm-provider-global)$(icon llm-provider-global)"* ]]
}

@test "leads the model with the icon of its vendor, without the vendor prefix" {
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "${lines[0]}" == *"large"*"$(icon llm-vendor-anthropic) claude-sonnet-5-5" ]]
  [[ "${lines[1]}" == *"$(icon llm-vendor-openai) gpt-oss-120b" ]]
  [[ "${lines[1]}" != *"openai/"* ]]
}

@test "shows a model of a vendor without icon by its bare name" {
  bats_run_zsh "llm-model-list | text-ansi-remove"
  [[ "${lines[2]}" == *"groq/gemma"*"  gemma-3-27b" ]]
}

@test "colors the alias with the alias color" {
  bats_run_zsh "llm-model-list"
  [[ "${lines[0]}" == *"$(color_sequence llm-alias)large"* ]]
}

@test "colors the model by its vendor, whichever provider hosts it" {
  bats_run_zsh "llm-model-list"
  [[ "${lines[1]}" == *"$(color_sequence llm-vendor-openai)$(icon llm-vendor-openai) gpt-oss-120b"* ]]
  [[ "${lines[2]}" == *"$(color_sequence llm-vendor-google)gemma-3-27b"* ]]
}

@test "keeps the default color for an unknown vendor" {
  bats_run_zsh "llm-model-list"
  [[ "${lines[3]}" == *"$(color_sequence ai-default)mystery-1"* ]]
}

@test "fails when no model is configured" {
  llm-model-list-raw() { return 0; }
  bats_mock llm-model-list-raw
  bats_run_zsh "llm-model-list"
  [[ "$status" -eq 1 ]]
}
