bats_load_library 'helper'

# A Catalog of its own, so the measures of the real one do not matter
setup() {
  bats_tmp_dir
  cat >"$BATS_TMP_DIR/models.jsonc" <<'JSON'
{
  "groq": {
    "model-a": {
      "price": { "perMillionTokens": { "input": 0.05, "output": 0.22, "cachedInput": null }, "prompt": null },
      "speed": { "prompt": null },
      "quality": { "prompt": null, "commit": null },
      "vendor": "acme", "hidden": false
    }
  },
  "anthropic": {
    "model-b": {
      "price": { "perMillionTokens": { "input": 2, "output": 10, "cachedInput": null }, "prompt": null },
      "speed": { "prompt": null },
      "quality": { "prompt": null, "commit": null },
      "vendor": "acme", "hidden": false
    }
  },
  "together": {
    "acme/model-c": {
      "price": { "perMillionTokens": { "input": 1, "output": 3, "cachedInput": null }, "prompt": null },
      "speed": { "prompt": null },
      "quality": { "prompt": null, "commit": null },
      "vendor": "acme", "hidden": false
    }
  }
}
JSON
  export LLM_BENCHMARK_CATALOG="$BATS_TMP_DIR/models.jsonc"
}

@test "prints one line per model, starting with the five raw fields" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"groq/model-a▮groq▮openai▮model-a▮acme"* ]]
  [[ "$output" == *"anthropic/model-b▮anthropic▮anthropic▮model-b▮acme"* ]]
}

@test "lists the global aliases before the aliases of the providers" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "${lines[0]%%▮*}" != */* ]]
  # No name without a slash comes after the first provider/name
  bats_run_zsh "llm-model-list-raw --all | awk -F'▮' '\$1 ~ /\// { seen = 1; next } seen' | wc -l"
  [[ "$output" == "0" ]]
}

@test "prints ten fields per line" {
  bats_run_zsh "llm-model-list-raw --all | awk -F'▮' 'NF != 10' | wc -l"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "0" ]]
}

@test "leaves the measures of a model not benchmarked yet empty" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$output" == *"groq/model-a▮groq▮openai▮model-a▮acme▮▮▮▮▮"* ]]
  [[ "$output" == *"anthropic/model-b▮anthropic▮anthropic▮model-b▮acme▮▮▮▮▮"* ]]
}

@test "prints the price and the speed of a pass, not the static prices" {
  local model='"price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.0013 }, "speed": { "prompt": 4.2 }, "quality": { "prompt": 0.5, "commit": null }, "vendor": "acme", "hidden": false'
  cat >"$BATS_TMP_DIR/models.jsonc" <<JSON
{
  "groq": {
    "model-measured": { $model }
  }
}
JSON
  export LLM_BENCHMARK_CATALOG="$BATS_TMP_DIR/models.jsonc"
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$output" == *"groq/model-measured▮groq▮openai▮model-measured▮acme▮0.0013▮0.5▮4.2▮▮true"* ]]
}

@test "lists the unaliased catalog models of a provider" {
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$output" == *"together/acme/model-c▮together▮openai▮acme/model-c▮acme▮"* ]]
}

@test "lists the same models with and without --all when none is hidden" {
  bats_run_zsh "llm-model-list-raw --all | wc -l"
  local all=$output
  bats_run_zsh "llm-model-list-raw | wc -l"
  [[ "$output" -eq "$all" ]]
}

# Print the fingerprint of the benchmark that is current now
_current_fingerprint() {
  local libFolder="$OROSHI_ROOT/tools/term/zsh/config/functions/autoload/ai/llm/__lib"
  node --input-type=module --eval "
    import { computeBenchmarkFingerprint } from '$libFolder/computeBenchmarkFingerprint.js';
    import { ATTEMPTS } from '$libFolder/attempts.js';
    console.log(await computeBenchmarkFingerprint({ attempts: ATTEMPTS }));
  "
}

@test "ends each line with the stale flag, true unless the fingerprint is the current one" {
  local current="$(_current_fingerprint)"
  local model='"price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.01 }, "speed": { "prompt": 30 }, "quality": { "prompt": 0.5, "commit": null }, "vendor": "acme", "hidden": false'
  cat >"$BATS_TMP_DIR/models.jsonc" <<JSON
{
  "groq": {
    "model-current": { $model, "fingerprint": "$current" },
    "model-other": { $model, "fingerprint": "0000000000000000" },
    "model-absent": { $model }
  }
}
JSON
  export LLM_BENCHMARK_CATALOG="$BATS_TMP_DIR/models.jsonc"
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$status" -eq 0 ]]
  [[ "$(echo "$output" | grep '^groq/model-current▮')" == *"▮false" ]]
  [[ "$(echo "$output" | grep '^groq/model-other▮')" == *"▮true" ]]
  [[ "$(echo "$output" | grep '^groq/model-absent▮')" == *"▮true" ]]
}

@test "prints the reliability of a measured model before the stale flag" {
  local model='"price": { "perMillionTokens": { "input": 1, "output": 4, "cachedInput": null }, "prompt": 0.0013 }, "speed": { "prompt": 4.2 }, "quality": { "prompt": 0.5, "commit": null }, "reliability": { "prompt": 0.875 }, "vendor": "acme", "hidden": false'
  cat >"$BATS_TMP_DIR/models.jsonc" <<JSON
{
  "groq": {
    "model-measured": { $model }
  }
}
JSON
  export LLM_BENCHMARK_CATALOG="$BATS_TMP_DIR/models.jsonc"
  bats_run_zsh "llm-model-list-raw --all"
  [[ "$output" == *"groq/model-measured▮groq▮openai▮model-measured▮acme▮0.0013▮0.5▮4.2▮0.875▮true"* ]]
}
