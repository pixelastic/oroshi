bats_load_library 'helper'

setup() {
  libFolder="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib"
}

@test "no function of the library matches the old dl-<part>-<verb> pattern" {
  run grep -nE '^function dl-[a-z]+-[a-z]+' "$libFolder"/*.zsh
  [[ "$status" -eq 1 ]]
}
