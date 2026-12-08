bats_load_library 'helper'

setup() {
  BASE_PROFILE="$OROSHI_ROOT/tools/ai/nono/oroshi-base.json"
}

@test "base profile is valid JSON" {
  run jq empty "$BASE_PROFILE"

  [[ "$status" -eq 0 ]]
}

@test "base profile denies the identity, ssh and gnupg folders" {
  run jq --raw-output '.filesystem.deny[]' "$BASE_PROFILE"

  [[ "$output" == *'$HOME/.age'* ]]
  [[ "$output" == *'$HOME/.ssh'* ]]
  [[ "$output" == *'$HOME/.gnupg'* ]]
}

@test "editable profile extends the base profile" {
  run jq --raw-output '.extends' "$OROSHI_ROOT/private/config/ai/nono/oroshi.json"

  [[ "$output" == "oroshi-base" ]]
}

@test "editable profile sets the sandbox flag and filters the environment" {
  run jq --raw-output '.environment.set_vars.OROSHI_SANDBOX, (.environment.allow_vars | index("PATH"))' "$OROSHI_ROOT/private/config/ai/nono/oroshi.json"

  [[ "${lines[0]}" == "1" ]]
  [[ "${lines[1]}" != "null" ]]
}
