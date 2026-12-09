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

@test "profile allows the eslint_d daemon ports" {
  local preload="$OROSHI_ROOT/scripts/bin/eslint_d/__lib/preload.js"
  local min="$(sed --silent 's/^const PORT_MIN = \([0-9]*\);$/\1/p' "$preload")"
  local max="$(sed --silent 's/^const PORT_MAX = \([0-9]*\);$/\1/p' "$preload")"

  run jq --compact-output '.network.open_port_range' "$PROFILE"

  [[ "$output" == "[[$min,$max]]" ]]
}
