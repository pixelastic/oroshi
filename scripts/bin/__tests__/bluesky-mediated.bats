bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # A throw-away checkout: the dispatcher finds the Bluesky lib next to itself
  BLUESKY_ROOT="$BATS_TMP_DIR/root"
  local blueskyFolder="$BLUESKY_ROOT/tools/term/zsh/config/functions/autoload/api/bluesky"
  mkdir --parents "$BLUESKY_ROOT/scripts/bin" "$blueskyFolder/__lib/bin"
  cp "$OROSHI_ROOT/scripts/bin/bluesky-mediated" "$BLUESKY_ROOT/scripts/bin/bluesky-mediated"

  cat >"$blueskyFolder/__lib/bin/bluesky-post-fake.js" <<'JS'
import { stdin, argv, exit } from 'node:process';

let input = '';
for await (const chunk of stdin) {
  input += chunk;
}
console.log(`args=${argv.slice(2).join('|')}`);
console.log(`stdin=${input.trim()}`);
exit(3);
JS
  echo "console.log('logged in')" >"$blueskyFolder/__lib/bin/bluesky-login.js"
  echo '{"type":"module"}' >"$blueskyFolder/__lib/package.json"
}

@test "refuses an unknown script name" {
  bats_run_zsh "$BLUESKY_ROOT/scripts/bin/bluesky-mediated bluesky-post-unknown"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"bluesky-post-unknown"* ]]
}

@test "refuses a script name that climbs out of the bin folder" {
  bats_run_zsh "$BLUESKY_ROOT/scripts/bin/bluesky-mediated ../../../../../../../../../../../../tmp/evil"
  [[ "$status" -ne 0 ]]
}

@test "refuses bluesky-login, which is interactive" {
  bats_run_zsh "$BLUESKY_ROOT/scripts/bin/bluesky-mediated bluesky-login"
  [[ "$status" -ne 0 ]]
  [[ "$output" != *"logged in"* ]]
}

@test "refuses to run without a script name" {
  bats_run_zsh "$BLUESKY_ROOT/scripts/bin/bluesky-mediated"
  [[ "$status" -ne 0 ]]
}

@test "passes arguments and the exit code through" {
  bats_run_zsh "$BLUESKY_ROOT/scripts/bin/bluesky-mediated bluesky-post-fake one --flag 'two words'"
  [[ "$status" -eq 3 ]]
  [[ "$output" == *"args=one|--flag|two words"* ]]
}

@test "passes stdin through" {
  bats_run_zsh "echo piped | $BLUESKY_ROOT/scripts/bin/bluesky-mediated bluesky-post-fake"
  [[ "$output" == *"stdin=piped"* ]]
}
