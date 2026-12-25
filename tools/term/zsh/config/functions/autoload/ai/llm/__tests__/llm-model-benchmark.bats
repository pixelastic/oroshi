bats_load_library 'helper'

# The fake llm-prompt never reaches a Model. It logs when each call starts and
# ends, and what it received. Its answer is a valid document of the JSON
# problem for the calls 1 to 3, a valid module of the JavaScript problem for the
# calls 4 to 6, a valid script of the ZSH problem for the calls 7 to 9, and a
# valid program of the Go problem for the calls 10 to 12. The call numbered
# $FAKE_SLOW_CALL hangs, and $FAKE_FAIL_CALL fails
setup() {
  bats_tmp_dir

  # A Catalog of its own, so the real one is never written
  cat >"$BATS_TMP_DIR/models.jsonc" <<'JSON'
// Catalog of the tests
{
  "groq": {
    "test-model": {
      "price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": null },
      "speed": { "prompt": null },
      "quality": { "prompt": null, "commit": 12 },
      "vendor": "acme", "hidden": false
    },
    "good-model": {
      "price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.01 },
      "speed": { "prompt": 3 },
      "quality": { "prompt": 0.5, "commit": null },
      "reliability": { "prompt": 1 },
      "vendor": "acme", "hidden": false
    },
    "bad-model": {
      "price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.05 },
      "speed": { "prompt": 100 },
      "quality": { "prompt": 0.2, "commit": null },
      "reliability": { "prompt": 0.5 },
      "vendor": "acme", "hidden": false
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
    local count=$(( $(cat "$BATS_TMP_DIR/calls" 2>/dev/null || echo 0) + 1 ))
    echo $count > "$BATS_TMP_DIR/calls"
    echo "start $count" >> "$BATS_TMP_DIR/events"
    printf '%s\n' "$@" > "$BATS_TMP_DIR/args.$count"
    cat > "$BATS_TMP_DIR/stdin.$count"
    sleep 0.2
    [[ "$count" == "$FAKE_SLOW_CALL" ]] && sleep 30
    if [[ "$count" == "$FAKE_FAIL_CALL" ]]; then
      echo "Unknown secret GROQ_API_KEY, set it with: secret-write GROQ_API_KEY" >&2
      return 1
    fi
    echo "end $count" >> "$BATS_TMP_DIR/events"
    local document
    if (( count > 9 )); then
      document='package slots

import "sort"

type Slot struct {
	Start int
	End   int
	Label string
}

func Merge(slots []Slot) []Slot {
	sorted := append([]Slot(nil), slots...)
	sort.SliceStable(sorted, func(i, j int) bool {
		if sorted[i].Start != sorted[j].Start {
			return sorted[i].Start < sorted[j].Start
		}
		return sorted[i].Label < sorted[j].Label
	})
	merged := []Slot{}
	for _, slot := range sorted {
		last := len(merged) - 1
		for last >= 0 && merged[last].Label != slot.Label {
			last--
		}
		if last >= 0 && slot.Start <= merged[last].End {
			merged[last].End = max(merged[last].End, slot.End)
			continue
		}
		merged = append(merged, slot)
	}
	return merged
}'
    elif (( count > 6 )); then
      document='zparseopts -D -E -- a=flagA b=flagB c=flagC z=flagZ t+:=flagT
if (( $#flagA + $#flagB + $#flagC == 0 )); then
  print -u2 "missing option"
  exit 2
fi
if (( $#flagB && $#flagZ )); then
  print -u2 "z is forbidden with b"
  exit 2
fi
local count=1
for ((index = 2; index <= $#flagT; index += 2)); do
  print "$count: ${(U)flagT[index]}"
  (( count++ ))
done'
    elif (( count > 3 )); then
      document='export async function runAll(tasks, maxRetries) {
  const attempt = async (task) => {
    let error;
    for (let index = 0; index <= maxRetries; index++) {
      try {
        return { status: "ok", value: await task() };
      } catch (caught) {
        error = caught;
      }
    }
    return { status: "failed", error };
  };
  return Promise.all(tasks.map(attempt));
}'
    else
      document='{"_name":"3f2b8c1e-5a4d-4e7b-9c6a-1d2e3f4a5b6c","data":[{"title":"Apple Pie","slug":"applePie","tags":["apple"]},{"title":"Cherry Tart","slug":"cherryTart","tags":["cherry"]},{"title":"Pear Salad","slug":"pearSalad","tags":["pear"]}]}'
    fi
    jq --null-input --compact-output --arg response "$document" \
      '{response: $response, stats: {model: "groq/test-model", durationMs: 10000, inputTokens: 1000, outputTokens: 500, tokensPerSecond: 50, cost: 0.003}}'
  }
BASH
}

# Read a value of the test Catalog, once its comment lines are gone
_catalog() {
  sed '/^ *\/\//d' "$LLM_BENCHMARK_CATALOG" | jq --raw-output "$1"
}

@test "makes 3 calls per problem, one after the other" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" -eq 12 ]]
  [[ "$(tr '\n' ' ' <"$BATS_TMP_DIR/events")" == "start 1 end 1 start 2 end 2 start 3 end 3 start 4 end 4 start 5 end 5 start 6 end 6 start 7 end 7 start 8 end 8 start 9 end 9 start 10 end 10 start 11 end 11 start 12 end 12 " ]]
}

@test "sends the statement of the problem to llm-prompt, as JSON with stats" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$(cat "$BATS_TMP_DIR/args.1")" == $'--model\ngroq/test-model\n--json\n--stats' ]]
  [[ "$(cat "$BATS_TMP_DIR/stdin.1")" == *'`_name`'* ]]
}

@test "writes the three measures in the Catalog entry" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$(_catalog '.groq["test-model"].quality.prompt')" == "1" ]]
  [[ "$(_catalog '.groq["test-model"].speed.prompt')" == "40" ]]
  [[ "$(_catalog '.groq["test-model"].price.prompt')" == "0.012" ]]
}

@test "leaves the static price and the commit quality alone" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$(_catalog '.groq["test-model"].price.perMillionTokens | tojson')" == '{"input":1,"output":4,"cachedInput":null}' ]]
  [[ "$(_catalog '.groq["test-model"].quality.commit')" == "12" ]]
  [[ "$(grep --count 'Catalog of the tests' "$LLM_BENCHMARK_CATALOG")" -eq 1 ]]
}

# The other Models are measured with the current fingerprint, taken from a first benchmark
@test "recomputes hidden for the Models measured with the current fingerprint" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  local fingerprint="$(_catalog '.groq["test-model"].fingerprint')"
  sed -i "s/\"hidden\": false$/\"hidden\": false, \"fingerprint\": \"$fingerprint\"/" "$LLM_BENCHMARK_CATALOG"
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$(_catalog '.groq["bad-model"].hidden')" == "true" ]]
  [[ "$(_catalog '.groq["good-model"].hidden')" == "false" ]]
  [[ "$(_catalog '.groq["test-model"].hidden')" == "false" ]]
}

@test "counts a call that times out as a failed run, and goes on" {
  export FAKE_SLOW_CALL=2
  export LLM_BENCHMARK_TIMEOUT_MS=1500
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/calls")" -eq 12 ]]
  [[ "$(_catalog '.groq["test-model"].quality.prompt')" == "0.943" ]]
  [[ "$(_catalog '.groq["test-model"].speed.prompt')" == "40" ]]
}

@test "prints a progress line per call and a summary line" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$output" == *"[ 1/12 ] groq/test-model · problem 1 · attempt 1 · 0m00 · \$0.000"* ]]
  [[ "$output" == *"[ 12/12 ] groq/test-model · problem 4 · attempt 3 · "* ]]
  [[ "$output" == *"[ 12/12 ] groq/test-model · scoring the answers · "* ]]
  [[ "${lines[-1]}" == "groq/test-model · 100% passed · 100% reliable · 40.0s · \$0.0120" ]]
}

@test "fails with a clear message on a Model that is not in the Catalog" {
  bats_run_zsh "llm-model-benchmark groq/unknown-model"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"groq/unknown-model"*"not in the Catalog"* ]]
  [[ ! -f "$BATS_TMP_DIR/calls" ]]
}

@test "fails with the usage when no Model is given" {
  bats_run_zsh "llm-model-benchmark"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Usage"* ]]
  [[ ! -f "$BATS_TMP_DIR/calls" ]]
}

@test "stops with the message of llm-prompt, and leaves the Catalog as is" {
  export FAKE_FAIL_CALL=2
  local before="$(cat "$LLM_BENCHMARK_CATALOG")"
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Unknown secret GROQ_API_KEY"* ]]
  [[ "$(cat "$LLM_BENCHMARK_CATALOG")" == "$before" ]]
}

@test "names the call that failed" {
  export FAKE_FAIL_CALL=2
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$output" == *"Failed on [ 2/12 ] groq/test-model · problem 1 · attempt 2 · "* ]]
}

@test "prints its usage on --help" {
  bats_run_zsh "llm-model-benchmark --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"llm-model-benchmark <provider/model>"* ]]
}

@test "writes the current fingerprint in the Catalog entry" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  [[ "$(_catalog '.groq["test-model"].fingerprint')" =~ ^[0-9a-f]{16}$ ]]
  [[ "$(_catalog '.groq["good-model"].fingerprint')" == "null" ]]
}

@test "writes one record per call in the run file of the Model, next to the Catalog" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  local runFile="$BATS_TMP_DIR/benchmark-runs/groq/test-model.json"
  [[ "$(jq '.runs | length' "$runFile")" -eq 12 ]]
  [[ "$(jq --raw-output '.fingerprint' "$runFile")" =~ ^[0-9a-f]{16}$ ]]
  [[ "$(jq --compact-output '.price.perMillionTokens' "$runFile")" == '{"cachedInput":null,"input":1,"output":4}' ]]
  [[ "$(jq --compact-output '.runs[0] | [.problem, .durationMs, .inputTokens, .outputTokens]' "$runFile")" == '["json",10000,1000,500]' ]]
}

@test "--recompute gives the same measures as the run that saved the file" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  local summary="${lines[-1]}"
  sed -i 's/"quality": { "prompt": 1,/"quality": { "prompt": 0.1,/; s/"speed": { "prompt": 40 }/"speed": { "prompt": 1 }/' "$LLM_BENCHMARK_CATALOG"
  [[ "$(_catalog '.groq["test-model"].quality.prompt')" == "0.1" ]]
  bats_run_zsh "llm-model-benchmark --recompute groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "${lines[-1]}" == "$summary" ]]
  [[ "$(_catalog '.groq["test-model"].quality.prompt')" == "1" ]]
  [[ "$(_catalog '.groq["test-model"].speed.prompt')" == "40" ]]
  [[ "$(_catalog '.groq["test-model"].price.prompt')" == "0.012" ]]
}

@test "--recompute uses the price of the Catalog, so a changed price changes the cost" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  sed -i '0,/"input": 1,/s//"input": 2,/' "$LLM_BENCHMARK_CATALOG"
  bats_run_zsh "llm-model-benchmark --recompute groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ "$(_catalog '.groq["test-model"].price.prompt')" == "0.016" ]]
  [[ "${lines[-1]}" == "groq/test-model · 100% passed · 100% reliable · 40.0s · \$0.0160" ]]
}

@test "--recompute makes no call to a Model" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  rm "$BATS_TMP_DIR/calls"
  bats_run_zsh "llm-model-benchmark --recompute groq/test-model"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/calls" ]]
}

@test "--recompute fails with a message when the Model has no run file" {
  bats_run_zsh "llm-model-benchmark --recompute groq/test-model"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"groq/test-model"*"no run file"* ]]
}

@test "--recompute writes the fingerprint saved in the run file" {
  bats_run_zsh "llm-model-benchmark groq/test-model"
  local runFile="$BATS_TMP_DIR/benchmark-runs/groq/test-model.json"
  jq '.fingerprint = "fedcba9876543210"' "$runFile" >"$runFile.tmp" && mv "$runFile.tmp" "$runFile"
  bats_run_zsh "llm-model-benchmark --recompute groq/test-model"
  [[ "$(_catalog '.groq["test-model"].fingerprint')" == "fedcba9876543210" ]]
}

@test "--recompute fails with the usage when no Model is given" {
  bats_run_zsh "llm-model-benchmark --recompute"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"Usage"* ]]
}
