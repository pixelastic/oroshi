bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # A throw-away checkout: the dispatcher finds the Google libs next to itself
  GOOGLE_ROOT="$BATS_TMP_DIR/root"
  local googleFolder="$GOOGLE_ROOT/tools/term/zsh/config/functions/autoload/api/google"
  mkdir --parents "$GOOGLE_ROOT/scripts/bin" "$googleFolder/gcal/__lib/bin" "$googleFolder/__lib/bin"
  cp "$OROSHI_ROOT/scripts/bin/google-mediated" "$GOOGLE_ROOT/scripts/bin/google-mediated"

  cat >"$googleFolder/gcal/__lib/bin/gcal-fake.js" <<'JS'
import { stdin, argv, exit } from 'node:process';

let input = '';
for await (const chunk of stdin) {
  input += chunk;
}
console.log(`args=${argv.slice(2).join('|')}`);
console.log(`stdin=${input.trim()}`);
exit(3);
JS
  echo "console.log('logged in')" >"$googleFolder/__lib/bin/google-login.js"
  echo '{"type":"module"}' >"$googleFolder/gcal/__lib/package.json"
}

@test "refuses an unknown script name" {
  bats_run_zsh "$GOOGLE_ROOT/scripts/bin/google-mediated gcal-unknown"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"gcal-unknown"* ]]
}

@test "refuses a script name that climbs out of the bin folders" {
  bats_run_zsh "$GOOGLE_ROOT/scripts/bin/google-mediated ../../../../../../../../../../../../tmp/evil"
  [[ "$status" -ne 0 ]]
}

@test "refuses google-login, which is interactive" {
  bats_run_zsh "$GOOGLE_ROOT/scripts/bin/google-mediated google-login"
  [[ "$status" -ne 0 ]]
  [[ "$output" != *"logged in"* ]]
}

@test "refuses to run without a script name" {
  bats_run_zsh "$GOOGLE_ROOT/scripts/bin/google-mediated"
  [[ "$status" -ne 0 ]]
}

@test "passes arguments and the exit code through" {
  bats_run_zsh "$GOOGLE_ROOT/scripts/bin/google-mediated gcal-fake one --flag 'two words'"
  [[ "$status" -eq 3 ]]
  [[ "$output" == *"args=one|--flag|two words"* ]]
}

@test "passes stdin through" {
  bats_run_zsh "echo piped | $GOOGLE_ROOT/scripts/bin/google-mediated gcal-fake"
  [[ "$output" == *"stdin=piped"* ]]
}
