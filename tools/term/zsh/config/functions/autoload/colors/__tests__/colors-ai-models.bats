bats_load_library 'helper'

setup() {
  DIST_DIR="$OROSHI_ROOT/tools/term/zsh/config/theming/dist"
}

@test "dist/colors.json has ai-default and its bare ai alias" {
  run jq -r '[has("ai-default"), has("ai")] | join(" ")' "$DIST_DIR/colors.json"
  [[ "$output" = "true true" ]]
}

@test "ai-default keeps the previous value of ai" {
  run jq -r '."ai-default".hex' "$DIST_DIR/colors.json"
  [[ "$output" = "#b45309" ]]
}

@test "dist/colors.json has the six ai model colors" {
  run jq -r '[."ai-models-anthropic", ."ai-models-enablers", ."ai-models-openai", ."ai-models-gemma", ."ai-models-qwen", ."ai-models-glm"] | map(select(. != null)) | length' "$DIST_DIR/colors.json"
  [[ "$output" = "6" ]]
}

@test "dist/colors.zsh has the six ai model colors" {
  bats_run_zsh "source '${DIST_DIR}/colors.zsh' && echo \${(k)COLORS[(I)ai-models-*]} | wc -w"
  [[ "${lines[0]}" -eq 12 ]]
}

@test "ai model colors never repeat" {
  run jq -r '[to_entries[] | select(.key | startswith("ai-models-")) | .value.hex] | (length == 6 and length == (unique | length))' "$DIST_DIR/colors.json"
  [[ "$output" = "true" ]]
}
