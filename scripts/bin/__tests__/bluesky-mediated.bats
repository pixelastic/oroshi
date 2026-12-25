bats_load_library 'helper'

# Create in folder $1 a fake node that only prints $2
fake_node() {
  mkdir --parents "$1"
  printf '%s\n' '#!/usr/bin/zsh -f' "echo $2" >"$1/node"
  chmod +x "$1/node"
}

setup() {
  bats_tmp_dir

  # A throw-away checkout: the dispatcher finds the Bluesky lib next to itself
  BLUESKY_ROOT="$BATS_TMP_DIR/root"
  local blueskyFolder="$BLUESKY_ROOT/tools/term/zsh/config/functions/autoload/api/bluesky"
  mkdir --parents "$BLUESKY_ROOT/scripts/bin" "$blueskyFolder/__lib/bin"
  cp "$OROSHI_ROOT/scripts/bin/bluesky-mediated" "$BLUESKY_ROOT/scripts/bin/bluesky-mediated"

  # The dispatcher loads node-global from its own checkout
  local nodeFolder="tools/term/zsh/config/functions/autoload/node"
  mkdir --parents "$BLUESKY_ROOT/$nodeFolder"
  cp "$OROSHI_ROOT/$nodeFolder/node-global" "$BLUESKY_ROOT/$nodeFolder/node-global"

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

@test "runs the script with the global Node" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node
  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"

  # Remove the global Node from PATH: the dispatcher must find it on its own
  bats_run_zsh "path=(\${path:#\$OROSHI_FOLDER_STATE/node/bin}); $BLUESKY_ROOT/scripts/bin/bluesky-mediated bluesky-post-fake"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "global-node" ]]
}

@test "ignores another node placed first in PATH" {
  fake_node "$BATS_TMP_DIR/state/node/bin" global-node
  fake_node "$BATS_TMP_DIR/other" other-node
  export MOCK_OROSHI_FOLDER_STATE="$BATS_TMP_DIR/state"

  bats_run_zsh "PATH=$BATS_TMP_DIR/other:\$PATH $BLUESKY_ROOT/scripts/bin/bluesky-mediated bluesky-post-fake"
  [[ "$output" == "global-node" ]]
}
