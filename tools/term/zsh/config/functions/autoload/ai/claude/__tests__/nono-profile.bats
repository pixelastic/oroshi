bats_load_library 'helper'

setup() {
  PROFILE="$OROSHI_ROOT/private/config/ai/nono/oroshi.json"
}

@test "profile is valid JSON" {
  run jq empty "$PROFILE"

  [[ "$status" -eq 0 ]]
}

@test "profile denies the identity, ssh and gnupg folders" {
  run jq --raw-output ".filesystem.deny[]" "$PROFILE"

  [[ "$output" == *'$HOME/.age'* ]]
  [[ "$output" == *'$HOME/.ssh'* ]]
  [[ "$output" == *'$HOME/.gnupg'* ]]
}

@test "profile sets the sandbox flag and filters the environment" {
  run jq --raw-output '.environment.set_vars.OROSHI_SANDBOX, (.environment.allow_vars | index("PATH"))' "$PROFILE"

  [[ "${lines[0]}" == "1" ]]
  [[ "${lines[1]}" != "null" ]]
}
