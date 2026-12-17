bats_load_library 'helper'

@test "prints one line per alias, starting with the five raw fields" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"small▮groq▮openai▮openai/gpt-oss-20b▮openai"* ]]
  [[ "$output" == *"anthropic/small▮anthropic▮anthropic▮claude-haiku-5-5▮anthropic"* ]]
}

@test "lists the global aliases before the aliases of the providers" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "${lines[0]}" == "small▮"* ]]
  [[ "${lines[3]}" == "anthropic/"* ]]
}

@test "prints nine fields per line" {
  bats_run_zsh "llm-model-list-raw --all | awk -F'▮' 'NF != 9' | wc -l"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "0" ]]
}

@test "appends the price of the catalog entry, and leaves a null measure empty" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$output" == *"small▮groq▮openai▮openai/gpt-oss-20b▮openai▮0.05▮0.22▮▮"* ]]
  [[ "$output" == *"anthropic/medium▮anthropic▮anthropic▮claude-sonnet-5-5▮anthropic▮2▮10▮▮"* ]]
}

@test "lists the unaliased catalog models of a provider" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$output" == *"together/moonshotai/Kimi-K3▮together▮openai▮moonshotai/Kimi-K3▮moonshot▮"* ]]
}

@test "lists the same models with and without --all when none is hidden" {
  bats_run_zsh "llm-model-list-raw --all | wc -l"
  local all=$output
  bats_run_zsh "llm-model-list-raw | wc -l"
  [[ "$output" -eq "$all" ]]
}
