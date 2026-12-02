bats_load_library 'helper'

setup() {
  bats_tmp_dir

  LIB="$(dirname "$BATS_TEST_DIRNAME")/claude-cost-price.zsh"
}

# Print the cost of the models JSON given as argument
# Usage: price <modelsJson>
price() {
  bats_run_zsh "source '$LIB' && print -r -- '$1' | __claude-cost-price"
}

@test "prices each token type of a known model, with both cache tiers apart" {
  price '{"claude-sonnet-5-5":{"input":1000000,"output":1000000,"cacheRead":1000000,"cacheWrite5m":1000000,"cacheWrite1h":1000000}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" == "18.7" ]]

  price '{"claude-opus-5-5":{"input":1000000,"output":0,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}'
  [[ "$output" == "4" ]]
}

@test "matches a model id that has a suffix" {
  price '{"claude-haiku-4-5-20251001":{"input":1000000,"output":0,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}'
  [[ "$output" == "1" ]]
}

@test "sums the cost of several models and rounds to 2 decimals" {
  price '{"claude-sonnet-5-5":{"input":1,"output":0,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0},"claude-fable-5-1":{"input":0,"output":123457,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}'
  [[ "$output" == "6.17" ]]
}

@test "the synthetic model costs 0" {
  price '{"<synthetic>":{"input":1000000,"output":1000000,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}'
  [[ "$output" == "0" ]]
}

@test "an unknown model costs 0 for its tokens" {
  price '{"claude-unknown-9":{"input":1000000,"output":1000000,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0},"claude-opus-5-5":{"input":1000000,"output":0,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}'
  [[ "$output" == "4" ]]
}

# Print the unknown model ids of the models JSON given as argument
# Usage: unknown_models <modelsJson>
unknown_models() {
  bats_run_zsh "source '$LIB' && print -r -- '$1' | __claude-cost-price-unknown-models"
}

@test "lists the unknown model ids, sorted" {
  unknown_models '{"zzz-model":{},"claude-opus-5-5":{},"aaa-model":{}}'
  [[ "$status" -eq 0 ]]
  [[ "$output" == '["aaa-model","zzz-model"]' ]]
}

@test "does not list a known model, with or without suffix" {
  unknown_models '{"claude-haiku-4-5-20251001":{},"claude-sonnet-5-5":{}}'
  [[ "$output" == "[]" ]]
}

@test "does not list the synthetic model" {
  unknown_models '{"<synthetic>":{},"claude-unknown-9":{}}'
  [[ "$output" == '["claude-unknown-9"]' ]]
}
