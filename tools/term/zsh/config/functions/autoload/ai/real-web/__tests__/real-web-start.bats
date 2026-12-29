bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  # The tests may run inside the sandbox
  unset OROSHI_SANDBOX
  export REAL_WEB_CHROME_PORT=39299
  export REAL_WEB_CHROME_ATTEMPTS=5
  export CALLS="$BATS_TMP_DIR/calls"

  # Chrome answers the port once the detached launch happened. No fake server runs.
  export CHROME_UP="$BATS_TMP_DIR/chrome-up"
  curl() { [[ -f "$CHROME_UP" ]]; }
  process-detach() {
    print -r -- "$*" >>"$CALLS"
    touch "$CHROME_UP"
  }
  bats_mock curl process-detach
}

@test "says that Chrome already runs, and launches nothing" {
  touch "$CHROME_UP"
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Chrome already runs on port 39299. Nothing done. Use --force to restart it." ]]
  [[ ! -f "$CALLS" ]]
}

@test "starts Chrome with the launcher on the default profile folder" {
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == *"/tools/ai/dev-browser/chrome --user-data-dir=$HOME/.dev-browser/v1/chrome-profiles/chrome" ]]
}

@test "starts Chrome outside the unit of the caller" {
  bats_run_zsh "real-web-start"
  [[ "$(cat "$CALLS")" == "systemd-run --user --scope "* ]]
}

@test "waits until the port answers" {
  # Chrome answers on the third probe only
  curl() {
    print -r -- probe >>"$BATS_TMP_DIR/probes"
    [[ "$(wc --lines <"$BATS_TMP_DIR/probes")" -ge 3 ]]
  }
  bats_mock curl
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
}

@test "starts Chrome once when called twice" {
  bats_run_zsh "real-web-start; real-web-start"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines <"$CALLS")" -eq 1 ]]
}

@test "fails with a message that names the port when Chrome never answers" {
  process-detach() { print -r -- "$*" >>"$CALLS"; }
  bats_mock process-detach
  bats_run_zsh "real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"did not answer on port 39299"* ]]
}

@test "fails and launches nothing inside the sandbox" {
  export OROSHI_SANDBOX=1
  bats_run_zsh "real-web-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Ask the user to run"*"real-web-start"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "succeeds inside the sandbox when Chrome runs" {
  export OROSHI_SANDBOX=1
  touch "$CHROME_UP"
  bats_run_zsh "real-web-start"
  [[ "$status" -eq 0 ]]
}

# Record the port and the command of the launch
record_launch() {
  process-detach() {
    print -r -- "port=$(printenv REAL_WEB_CHROME_PORT) $*" >>"$CALLS"
    touch "$CHROME_UP"
  }
  # The port answers once launched, and the probe records its URL
  curl() {
    print -r -- "${@: -1}" >>"$BATS_TMP_DIR/probes"
    [[ -f "$CHROME_UP" ]]
  }
  bats_mock curl process-detach
}

# Running Chrome that real-web-stop closes
fake_running_chrome() {
  touch "$CHROME_UP"
  real-web-stop() {
    print -r -- "stop $*" >>"$CALLS"
    rm "$CHROME_UP"
  }
  bats_mock real-web-stop
}

@test "fails and launches nothing with --port alone" {
  bats_run_zsh "real-web-start --port 39298"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--port and --profile-dir go together"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "fails and launches nothing with --profile-dir alone" {
  bats_run_zsh "real-web-start --profile-dir $BATS_TMP_DIR/profile"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--port and --profile-dir go together"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "starts Chrome on the given port and profile folder" {
  record_launch
  bats_run_zsh "real-web-start --port 39298 --profile-dir $BATS_TMP_DIR/profile"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$CALLS")" == "port=39298 "*" --user-data-dir=$BATS_TMP_DIR/profile" ]]
  [[ "$(cat "$BATS_TMP_DIR/probes")" == *":39298/"* ]]
  [[ "$(cat "$BATS_TMP_DIR/probes")" != *":39299/"* ]]
}

@test "stops then starts Chrome with --force" {
  fake_running_chrome
  bats_run_zsh "real-web-start --force"
  [[ "$status" -eq 0 ]]
  [[ "$(head --lines 1 "$CALLS")" == "stop --port 39299" ]]
  [[ "$(tail --lines 1 "$CALLS")" == "systemd-run "* ]]
}

@test "fails and stops nothing with --force inside the sandbox" {
  fake_running_chrome
  export OROSHI_SANDBOX=1
  bats_run_zsh "real-web-start --force"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--force"*"outside the sandbox"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "fails with --force when the port still answers after the stop" {
  touch "$CHROME_UP"
  real-web-stop() { return 0; }
  bats_mock real-web-stop
  bats_run_zsh "real-web-start --force"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Port 39299 still answers"* ]]
  [[ ! -f "$CALLS" ]]
}

@test "names the options in the sandbox message" {
  export OROSHI_SANDBOX=1
  bats_run_zsh "real-web-start --port 39298 --profile-dir /tmp/profile"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"real-web-start --port 39298 --profile-dir /tmp/profile"* ]]
}
