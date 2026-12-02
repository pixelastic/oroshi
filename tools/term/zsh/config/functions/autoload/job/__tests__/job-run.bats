bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # State and units go in sandbox folders, never in the real ones
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  JOB_FOLDER="$BATS_TMP_DIR/state/jobs/scan"
  HISTORY="$BATS_TMP_DIR/state/jobs/history.jsonl"
  UNIT_FOLDER="$BATS_TMP_DIR/config/systemd/user"

  # systemctl succeeds for every call and records them, so no real timer ever starts or the machine suspends
  systemctl() {
    echo "$@" >>"$BATS_TMP_DIR/systemctl-calls"
    return 0
  }

  # The session is active unless a test says otherwise, and sleep returns at once
  echo no >"$BATS_TMP_DIR/idle"
  loginctl() { cat "$BATS_TMP_DIR/idle"; }
  sleep() { return 0; }
  # The lock records its calls and its start and end, then runs the command it receives and keeps its exit code
  job-inhibit-run() {
    echo "$@" >>"$BATS_TMP_DIR/inhibit-calls"
    echo lock-start >>"$BATS_TMP_DIR/events"
    local exitCode=0
    "$@" || exitCode=$?
    echo lock-end >>"$BATS_TMP_DIR/events"
    return "$exitCode"
  }
  # The network is online unless a test says otherwise, and the wait records its arguments and its call
  network-wait-online() {
    echo "$@" >>"$BATS_TMP_DIR/network-calls"
    echo network-wait >>"$BATS_TMP_DIR/events"
    [[ ! -e "$BATS_TMP_DIR/offline" ]]
  }
  logger() { echo "logger $*" >>"$BATS_TMP_DIR/logger-calls"; }
  bats_mock systemctl loginctl sleep job-inhibit-run network-wait-online logger

  # ok.sh prints on both streams and succeeds, fail.sh does the same and exits 3
  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\npwd >"$BATS_TMP_DIR/pwd"\necho out-text\necho err-text >&2\n' >"$BATS_TMP_DIR/scripts/ok.sh"
  printf '#!/usr/bin/env zsh\necho out-text\necho err-text >&2\nexit 3\n' >"$BATS_TMP_DIR/scripts/fail.sh"
  chmod +x "$BATS_TMP_DIR/scripts/ok.sh" "$BATS_TMP_DIR/scripts/fail.sh"
}

@test "runs the script in its own folder" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/pwd")" == "$BATS_TMP_DIR/scripts" ]]
}

@test "appends a history line with name, script, start, end and exit code" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$(wc --lines <"$HISTORY")" -eq 1 ]]
  [[ "$(jq --raw-output '.name' "$HISTORY")" == "scan" ]]
  [[ "$(jq --raw-output '.script' "$HISTORY")" == "$BATS_TMP_DIR/scripts/fail.sh" ]]
  [[ "$(jq --raw-output '.start' "$HISTORY")" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$ ]]
  [[ "$(jq --raw-output '.end' "$HISTORY")" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$ ]]
  [[ "$(jq --raw-output '.exitCode' "$HISTORY")" == "3" ]]
}

@test "shares one history file between jobs" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  bats_run_zsh "job-run --name other --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$(wc --lines <"$HISTORY")" -eq 2 ]]
  [[ "$(jq --raw-output '.name' "$HISTORY" | paste --serial --delimiters=,)" == "scan,other" ]]
}

@test "saves stdout and stderr in two files when the script fails" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  local outFiles=("$JOB_FOLDER"/*.stdout)
  local errFiles=("$JOB_FOLDER"/*.stderr)
  [[ "${#outFiles[@]}" -eq 1 ]]
  [[ "${#errFiles[@]}" -eq 1 ]]
  [[ "$(<"${outFiles[0]}")" == "out-text" ]]
  [[ "$(<"${errFiles[0]}")" == "err-text" ]]
}

@test "saves no output when the script succeeds without debug" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ -z "$(ls "$JOB_FOLDER" 2>/dev/null)" ]]
}

@test "saves output when the script succeeds with debug" {
  bats_run_zsh "OROSHI_JOB_DEBUG=1 job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  local outFiles=("$JOB_FOLDER"/*.stdout)
  [[ "${#outFiles[@]}" -eq 1 ]]
  [[ "$(<"${outFiles[0]}")" == "out-text" ]]
}

@test "keeps only the last 20 saved runs of a job" {
  mkdir -p "$JOB_FOLDER"
  for day in {01..25}; do
    touch "$JOB_FOLDER/2020-01-${day}_00-00-00.stdout" "$JOB_FOLDER/2020-01-${day}_00-00-00.stderr"
  done
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  local outFiles=("$JOB_FOLDER"/*.stdout)
  local errFiles=("$JOB_FOLDER"/*.stderr)
  [[ "${#outFiles[@]}" -eq 20 ]]
  [[ "${#errFiles[@]}" -eq 20 ]]
  [[ ! -e "$JOB_FOLDER/2020-01-01_00-00-00.stdout" ]]
  [[ ! -e "$JOB_FOLDER/2020-01-06_00-00-00.stderr" ]]
  [[ -e "$JOB_FOLDER/2020-01-07_00-00-00.stdout" ]]
}

@test "keeps only the last 20 saved runs of a job under hostile glob options" {
  mkdir -p "$JOB_FOLDER"
  for day in {01..25}; do
    touch "$JOB_FOLDER/2020-01-${day}_00-00-00.stdout" "$JOB_FOLDER/2020-01-${day}_00-00-00.stderr"
  done
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  local defaultKept
  defaultKept="$(printf "%s\n" "$JOB_FOLDER"/2020-*)"
  rm -f "$JOB_FOLDER"/*
  for day in {01..25}; do
    touch "$JOB_FOLDER/2020-01-${day}_00-00-00.stdout" "$JOB_FOLDER/2020-01-${day}_00-00-00.stderr"
  done
  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$(printf "%s\n" "$JOB_FOLDER"/2020-*)" == "$defaultKept" ]]
  local outFiles=("$JOB_FOLDER"/*.stdout)
  local errFiles=("$JOB_FOLDER"/*.stderr)
  [[ "${#outFiles[@]}" -eq 20 ]]
  [[ "${#errFiles[@]}" -eq 20 ]]
  [[ ! -e "$JOB_FOLDER/2020-01-01_00-00-00.stdout" ]]
  [[ -e "$JOB_FOLDER/2020-01-07_00-00-00.stdout" ]]
}

@test "keeps every history line when it prunes files" {
  mkdir -p "$JOB_FOLDER"
  for day in {01..25}; do
    touch "$JOB_FOLDER/2020-01-${day}_00-00-00.stdout" "$JOB_FOLDER/2020-01-${day}_00-00-00.stderr"
    echo '{"name":"scan"}' >>"$HISTORY"
  done
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$(wc --lines <"$HISTORY")" -eq 26 ]]
}

@test "deletes a one-shot after a success" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/ok.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ ! -e "$UNIT_FOLDER/oroshi-job-scan.service" ]]
}

@test "keeps a one-shot after a failure" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/fail.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ -e "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ -e "$UNIT_FOLDER/oroshi-job-scan.service" ]]
}

@test "exits with the exit code of the script" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$status" -eq 3 ]]
}

@test "keeps a recurring job after a success" {
  bats_run_zsh "job-add --name scan --daily --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/ok.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ -e "$UNIT_FOLDER/oroshi-job-scan.timer" ]]
  [[ -e "$UNIT_FOLDER/oroshi-job-scan.service" ]]
}

@test "records the start date it is given" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh --start 2026-01-02T03:04:05"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.start' "$HISTORY")" == "2026-01-02T03:04:05" ]]
}

@test "suspends the machine after a run when the session stays idle" {
  echo yes >"$BATS_TMP_DIR/idle"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/systemctl-calls")" == *"suspend"* ]]
}

@test "suspends the machine after a failed run, and still exits with the exit code of the script" {
  echo yes >"$BATS_TMP_DIR/idle"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$status" -eq 3 ]]
  [[ "$(<"$BATS_TMP_DIR/systemctl-calls")" == *"suspend"* ]]
}

@test "does not suspend the machine after a run on an active session" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/systemctl-calls" 2>/dev/null)" != *"suspend"* ]]
}

@test "runs the script through job-inhibit-run" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/inhibit-calls")" == "$BATS_TMP_DIR/scripts/ok.sh" ]]
}

@test "holds the lock around the script only, and suspends after the run is recorded" {
  printf '#!/usr/bin/env zsh\necho script >>"$BATS_TMP_DIR/events"\n' >"$BATS_TMP_DIR/scripts/log.sh"
  chmod +x "$BATS_TMP_DIR/scripts/log.sh"
  # The suspend check records how many history lines exist when it runs
  job-suspend-idle() {
    echo "suspend-idle history=$(wc --lines <"$BATS_TMP_DIR/state/jobs/history.jsonl")" >>"$BATS_TMP_DIR/events"
  }
  bats_mock job-suspend-idle

  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/log.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(paste --serial --delimiters=, "$BATS_TMP_DIR/events")" == "network-wait,lock-start,script,lock-end,suspend-idle history=1" ]]
}

@test "waits for the network with a 120 second timeout before the script starts" {
  printf '#!/usr/bin/env zsh\necho script >>"$BATS_TMP_DIR/events"\n' >"$BATS_TMP_DIR/scripts/log.sh"
  chmod +x "$BATS_TMP_DIR/scripts/log.sh"

  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/log.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$BATS_TMP_DIR/network-calls")" == "120" ]]
  [[ "$(paste --serial --delimiters=, "$BATS_TMP_DIR/events")" == "network-wait,lock-start,script,lock-end" ]]
}

@test "logs a journal warning when the wait times out" {
  touch "$BATS_TMP_DIR/offline"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$(grep --count '^logger --tag oroshi-job' "$BATS_TMP_DIR/logger-calls")" -eq 1 ]]
  [[ "$(<"$BATS_TMP_DIR/logger-calls")" == *"120"* ]]
}

@test "runs the script after a timeout" {
  touch "$BATS_TMP_DIR/offline"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/fail.sh"
  [[ "$status" -eq 3 ]]
  [[ "$(<"$BATS_TMP_DIR/inhibit-calls")" == "$BATS_TMP_DIR/scripts/fail.sh" ]]
}

@test "does not log a warning when the network is online" {
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/ok.sh"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/logger-calls" ]]
}
