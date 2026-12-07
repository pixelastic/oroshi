bats_load_library 'helper'

@test "prints one line per alias with the five raw fields" {
  bats_run_zsh "llm-model-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"small▮groq▮openai▮openai/gpt-oss-20b▮openai"* ]]
  [[ "$output" == *"anthropic/small▮anthropic▮anthropic▮claude-haiku-5-5▮anthropic"* ]]
}

@test "lists the global aliases before the aliases of the providers" {
  bats_run_zsh "llm-model-list-raw"
  [[ "${lines[0]}" == "small▮"* ]]
  [[ "${lines[3]}" == "anthropic/"* ]]
}
