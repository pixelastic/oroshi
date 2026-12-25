bats_load_library 'helper'

# Create in folder $1 a fake node that only prints $2
fake_node() {
  mkdir --parents "$1"
  printf '%s\n' '#!/usr/bin/zsh -f' "echo $2" >"$1/node"
  chmod +x "$1/node"
}

setup() {
  bats_tmp_dir

  # A throw-away checkout: the dispatcher finds the Google libs next to itself
  GOOGLE_ROOT="$BATS_TMP_DIR/root"
  local googleFolder="$GOOGLE_ROOT/tools/term/zsh/config/functions/autoload/api/google"
  mkdir --parents "$GOOGLE_ROOT/scripts/bin" "$googleFolder/gcal/__lib/bin" "$googleFolder/__lib/bin"
  cp "$OROSHI_ROOT/scripts/bin/google-mediated" "$GOOGLE_ROOT/scripts/bin/google-mediated"

  # The dispatcher loads node-global from its own checkout
  local nodeFolder="tools/term/zsh/config/functions/autoload/node"
  mkdir --parents "$GOOGLE_ROOT/$nodeFolder"
  cp "$OROSHI_ROOT/$nodeFolder/node-global" "$GOOGLE_ROOT/$nodeFolder/node-global"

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

@test "runs the script with the global Node" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node
  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"

  # Remove the global Node from PATH: the dispatcher must find it on its own
  bats_run_zsh "path=(\${path:#\$OROSHI_FOLDER_STATE/node/bin}); $GOOGLE_ROOT/scripts/bin/google-mediated gcal-fake"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "global-node" ]]
}

@test "ignores another node placed first in PATH" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node
  fake_node "$BATS_TMP_DIR/other" other-node
  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"

  bats_run_zsh "PATH=$BATS_TMP_DIR/other:\$PATH $GOOGLE_ROOT/scripts/bin/google-mediated gcal-fake"
  [[ "$output" == "global-node" ]]
}
