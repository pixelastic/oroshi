bats_load_library 'helper'

setup() {
  bats_tmp_dir

  export LAUNCHER="${BATS_TEST_DIRNAME}/../chrome"
  unset REAL_WEB_CHROME_PORT

  # A fake binary prints its args, so no real Chrome starts
  export REAL_WEB_CHROME_BINARY="$BATS_TMP_DIR/google-chrome"
  printf '#!/bin/sh\nprintf "%%s\\n" "$@"\n' >"$REAL_WEB_CHROME_BINARY"
  chmod +x "$REAL_WEB_CHROME_BINARY"
}

@test "launches with the flags of the real web" {
  run "$LAUNCHER" --user-data-dir=/some/profile
  [[ "$status" -eq 0 ]]
  local expected
  for expected in \
    --user-data-dir=/some/profile \
    --remote-debugging-port=39222 \
    --ozone-platform=x11 \
    --class=oroshi-real-web \
    --disable-blink-features=AutomationControlled \
    --test-type \
    --no-first-run \
    --no-default-browser-check; do
    grep --line-regexp --quiet -- "$expected" <<<"$output"
  done
}

@test "replaces the port of the caller with the real web port" {
  REAL_WEB_CHROME_PORT=39299 run "$LAUNCHER" --remote-debugging-port=1234
  [[ "$(grep -- '--remote-debugging-port' <<<"$output" | tail --lines=1)" == "--remote-debugging-port=39299" ]]
}
