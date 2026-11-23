bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # State goes in a sandbox folder, never in the real one
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  JOBS_FOLDER="$BATS_TMP_DIR/state/jobs"
  HISTORY="$JOBS_FOLDER/history.jsonl"
  mkdir -p "$JOBS_FOLDER/scan"

  # The sandbox paths are longer than the default 80 columns of the table
  terminal-width() {
    REPLY=400
    [[ "$1" != "--reply" ]] && echo 400
    return 0
  }
  bats_mock terminal-width

  # Two runs of scan around one run of other. Only the first run of scan has files
  cat >"$HISTORY" <<'JSONL'
{"name":"scan","script":"/jobs/scan.sh","start":"2026-01-01T10:00:00","end":"2026-01-01T10:00:05","exitCode":3}
{"name":"other","script":"/jobs/other.sh","start":"2026-01-02T11:00:00","end":"2026-01-02T11:00:01","exitCode":0}
{"name":"scan","script":"/jobs/scan.sh","start":"2026-01-03T10:00:00","end":"2026-01-03T10:00:09","exitCode":0}
JSONL
  printf 'one\ntwo\n' >"$JOBS_FOLDER/scan/2026-01-01_10-00-00.stdout"
  printf 'oops\n' >"$JOBS_FOLDER/scan/2026-01-01_10-00-00.stderr"
}

@test "lists runs of one job only" {
  bats_run_zsh "job-run-list-raw --name scan"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == 2026-01-01\ 10:00:00* ]]
  [[ "${lines[1]}" == 2026-01-03\ 10:00:00* ]]
}

@test "prints date, exit code, line counts and file paths in the raw list" {
  bats_run_zsh "job-run-list-raw --name scan"
  local jobFolder="$BATS_TMP_DIR/state/jobs/scan"
  [[ "${lines[0]}" == "2026-01-01 10:00:00▮2026-01-01 10:00:05▮3▮2▮1▮${jobFolder}/2026-01-01_10-00-00.stdout▮${jobFolder}/2026-01-01_10-00-00.stderr▮/jobs/scan.sh" ]]
}

@test "leaves counts and paths empty in the raw list for a run with no files" {
  bats_run_zsh "job-run-list-raw --name scan"
  [[ "${lines[1]}" == "2026-01-03 10:00:00▮2026-01-03 10:00:09▮0▮▮▮▮▮/jobs/scan.sh" ]]
}

@test "lists runs as a table" {
  bats_run_zsh "job-run-list --name scan | text-ansi-remove"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == "2026-01-01 10:00:00  3  2  1  $BATS_TMP_DIR/state/jobs/scan/2026-01-01_10-00-00.stdout  $BATS_TMP_DIR/state/jobs/scan/2026-01-01_10-00-00.stderr" ]]
  [[ "${lines[1]}" =~ ^2026-01-03\ 10:00:00\ +0\ +-\ +-\ +-\ +-$ ]]
}

@test "fails when the named job is unknown" {
  bats_run_zsh "job-run-list --name missing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *'job "missing" not found'* ]]
}

@test "fails when the name is missing" {
  bats_run_zsh "job-run-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--name is required"* ]]
}

@test "lists the runs of a job under hostile options" {
  bats_run_zsh "job-run-list --name scan | text-ansi-remove"
  local expected="$output"

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-run-list --name scan | text-ansi-remove; [[ -o bare_glob_qual ]] && echo on || echo off"
  [[ "$status" -eq 0 ]]
  [[ "${output##*$'\n'}" == "off" ]]
  output="${output%$'\n'off}"
  [[ "$output" == *"2026-01-01 10:00:00"* ]]
  [[ "$output" == *"2026-01-03 10:00:00"* ]]
  [[ "$output" == "$expected" ]]
}
