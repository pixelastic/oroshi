bats_load_library 'helper'

# The fake llm-prompt never reaches a Model. A call to the judge (Claude Opus)
# picks the letter of the candidate message when $FAKE_JUDGE is "candidate", the
# letter of the reference when it is "reference", and A in any other case. Any
# other call is a candidate call: it answers "feat(test): candidate message", or
# fails when $FAKE_FAIL_CANDIDATE is set. Each call logs its start and end in
# $BATS_TMP_DIR/events, under a unique id, because calls run in parallel
setup() {
  bats_tmp_dir

  # A Catalog of its own, so the real one is never written
  cat >"$BATS_TMP_DIR/models.jsonc" <<'JSON'
// Catalog of the tests
{
  "groq": {
    "test-model": {
      "price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.002 },
      "speed": { "prompt": 30 },
      "quality": { "prompt": 50, "commit": null },
      "vendor": "acme", "hidden": false
    },
    "other-model": {
      "price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.05 },
      "speed": { "prompt": 10 },
      "quality": { "prompt": 20, "commit": 0.3 },
      "vendor": "acme", "hidden": true
    }
  }
}
JSON
  export LLM_BENCHMARK_CATALOG="$BATS_TMP_DIR/models.jsonc"
  export LLM_BENCHMARK_TIMEOUT_MS=60000
  eval "$(_mock_llm_prompt)"
  bats_mock llm-prompt
}

_mock_llm_prompt() {
  cat <<'BASH'
  llm-prompt() {
    local id="$(mktemp "$BATS_TMP_DIR/call.XXXXXX")"
    id=${id:t}
    echo "start $id" >> "$BATS_TMP_DIR/events"
    local model="$2"
    printf '%s\n' "$@" > "$BATS_TMP_DIR/args.$id"
    cat > "$BATS_TMP_DIR/stdin.$id"
    sleep 0.2
    echo "end $id" >> "$BATS_TMP_DIR/events"

    local answer="feat(test): candidate message"
    if [[ "$model" == "anthropic/claude-opus-5-5" ]]; then
      echo "judge $id" >> "$BATS_TMP_DIR/judge-calls"
      answer=A
      local candidateLetter=B
      grep --after-context=1 '^Message A:$' "$BATS_TMP_DIR/stdin.$id" | grep --quiet --fixed-strings --line-regexp "feat(test): candidate message" && candidateLetter=A
      local referenceLetter=A
      [[ "$candidateLetter" == "A" ]] && referenceLetter=B
      [[ "$FAKE_JUDGE" == "candidate" ]] && answer=$candidateLetter
      [[ "$FAKE_JUDGE" == "reference" ]] && answer=$referenceLetter
    elif [[ -n "$FAKE_FAIL_CANDIDATE" ]]; then
      echo "Unknown secret GROQ_API_KEY, set it with: secret-write GROQ_API_KEY" >&2
      return 1
    fi
    jq --null-input --compact-output --arg response "$answer" \
      '{response: $response, stats: {model: "x", durationMs: 100, inputTokens: 1000, outputTokens: 5, tokensPerSecond: 50, cost: 0.01}}'
  }
BASH
}

# Read a value of the test Catalog, once its comment lines are gone
_catalog() {
  sed '/^ *\/\//d' "$LLM_BENCHMARK_CATALOG" | jq --raw-output "$1"
}

@test "scores 1 when the candidate wins every fixture" {
  export FAKE_JUDGE=candidate
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(_catalog '.groq["test-model"].quality.commit')" == "1" ]]
}

@test "scores minus 1 when the candidate loses every fixture" {
  export FAKE_JUDGE=reference
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(_catalog '.groq["test-model"].quality.commit')" == "-1" ]]
}

@test "scores 0 when the judge ties every fixture" {
  export FAKE_JUDGE=tie
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(_catalog '.groq["test-model"].quality.commit')" == "0" ]]
}

@test "counts a failed candidate call as a loss, and never calls the judge for it" {
  export FAKE_FAIL_CANDIDATE=1
  export FAKE_JUDGE=candidate
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(_catalog '.groq["test-model"].quality.commit')" == "-1" ]]
  [[ ! -f "$BATS_TMP_DIR/judge-calls" ]]
}

@test "sends the input of each fixture to llm-prompt, as JSON with stats" {
  export FAKE_JUDGE=candidate
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  local candidateArgs=$'--model\ngroq/test-model\n--json\n--stats'
  local fixtureFile=("$BATS_TEST_DIRNAME"/../__data/commit-fixtures/01-*/input.txt)
  local candidateCalls=0
  local sentFirstFixture=0
  local argsFile
  for argsFile in "$BATS_TMP_DIR"/args.*; do
    [[ "$(cat "$argsFile")" == "$candidateArgs" ]] || continue
    candidateCalls=$((candidateCalls + 1))
    cmp --silent "${argsFile/args./stdin.}" "${fixtureFile[0]}" && sentFirstFixture=1
  done
  [[ "$candidateCalls" -eq 10 ]]
  [[ "$sentFirstFixture" -eq 1 ]]
}

@test "leaves hidden, price, speed and the prompt quality alone" {
  export FAKE_JUDGE=candidate
  local before="$(_catalog '[.groq[] | {hidden, price, speed, prompt: .quality.prompt}]')"
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  [[ "$(_catalog '[.groq[] | {hidden, price, speed, prompt: .quality.prompt}]')" == "$before" ]]
  [[ "$(_catalog '.groq["other-model"].quality.commit')" == "0.3" ]]
  [[ "$(grep --count 'Catalog of the tests' "$LLM_BENCHMARK_CATALOG")" -eq 1 ]]
}

@test "runs at most 4 fixtures at the same time" {
  export FAKE_JUDGE=candidate
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  local maxRunning="$(awk '
    $1 == "start" { running++; if (running > max) max = running }
    $1 == "end" { running-- }
    END { print max }
  ' "$BATS_TMP_DIR/events")"
  [[ "$maxRunning" -ge 2 ]]
  [[ "$maxRunning" -le 4 ]]
}

@test "prints a progress line per fixture and a summary line with the judge cost" {
  export FAKE_JUDGE=candidate
  bats_run_zsh "llm-model-benchmark-commit groq/test-model"
  [[ "$output" == *"[ 1/10 ] groq/test-model · wins 1 · ties 0 · losses 0 · \$0.020"* ]]
  [[ "$output" == *"[ 10/10 ] groq/test-model · wins 10 · ties 0 · losses 0 · \$0.200"* ]]
  [[ "${lines[-1]}" == "groq/test-model · wins 10 · ties 0 · losses 0 · score 1 · judge \$0.2000" ]]
}

@test "fails with a clear message on a Model that is not in the Catalog" {
  bats_run_zsh "llm-model-benchmark-commit groq/unknown-model"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"groq/unknown-model"*"not in the Catalog"* ]]
  [[ ! -f "$BATS_TMP_DIR/events" ]]
}

@test "fails with the usage when no Model is given" {
  bats_run_zsh "llm-model-benchmark-commit"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Usage"* ]]
  [[ ! -f "$BATS_TMP_DIR/events" ]]
}

@test "prints its usage on --help" {
  bats_run_zsh "llm-model-benchmark-commit --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"llm-model-benchmark-commit <provider/model>"* ]]
}
