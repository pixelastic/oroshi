bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # State goes in a sandbox folder, never in the real one
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  JOBS_FOLDER="$BATS_TMP_DIR/state/jobs"
  HISTORY="$JOBS_FOLDER/history.jsonl"
  mkdir -p "$JOBS_FOLDER/scan"

  # Three runs of scan, then one run of other:
  # 1 failed with both outputs, 2 succeeded with no files, 3 failed with both outputs
  cat >"$HISTORY" <<'JSONL'
{"name":"scan","script":"/jobs/scan.sh","start":"2026-01-01T10:00:00","end":"2026-01-01T10:00:05","exitCode":3}
{"name":"scan","script":"/jobs/scan.sh","start":"2026-01-02T10:00:00","end":"2026-01-02T10:00:01","exitCode":0}
{"name":"other","script":"/jobs/other.sh","start":"2026-01-02T11:00:00","end":"2026-01-02T11:00:01","exitCode":0}
{"name":"scan","script":"/jobs/scan.sh","start":"2026-01-03T10:00:00","end":"2026-01-03T10:00:09","exitCode":1}
JSONL
  printf 'first-out\n' >"$JOBS_FOLDER/scan/2026-01-01_10-00-00.stdout"
  printf 'first-err\n' >"$JOBS_FOLDER/scan/2026-01-01_10-00-00.stderr"
  printf 'last-out\n' >"$JOBS_FOLDER/scan/2026-01-03_10-00-00.stdout"
  printf 'last-err\n' >"$JOBS_FOLDER/scan/2026-01-03_10-00-00.stderr"
}

@test "selects the first run with index 1" {
  bats_run_zsh "job-run-read --name scan --index 1"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.start' <<<"$output")" == "2026-01-01 10:00:00" ]]
  [[ "$(jq --raw-output '.end' <<<"$output")" == "2026-01-01 10:00:05" ]]
  [[ "$(jq --raw-output '.name' <<<"$output")" == "scan" ]]
  [[ "$(jq --raw-output '.script' <<<"$output")" == "/jobs/scan.sh" ]]
  [[ "$(jq --raw-output '.exitCode' <<<"$output")" == "3" ]]
  [[ "$(jq --raw-output '.stdout' <<<"$output")" == "first-out" ]]
  [[ "$(jq --raw-output '.stderr' <<<"$output")" == "first-err" ]]
}

@test "selects the last run with index -1" {
  bats_run_zsh "job-run-read --name scan --index -1"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.start' <<<"$output")" == "2026-01-03 10:00:00" ]]
}

@test "selects the run before the last with index -2" {
  bats_run_zsh "job-run-read --name scan --index -2"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.start' <<<"$output")" == "2026-01-02 10:00:00" ]]
}

@test "selects a run by exact date" {
  bats_run_zsh "job-run-read --name scan --date '2026-01-01 10:00:00'"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.exitCode' <<<"$output")" == "3" ]]
  [[ "$(jq --raw-output '.stdout' <<<"$output")" == "first-out" ]]
}

@test "reads the last run when no selector is given" {
  bats_run_zsh "job-run-read --name scan"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.start' <<<"$output")" == "2026-01-03 10:00:00" ]]
  [[ "$(jq --raw-output '.stdout' <<<"$output")" == "last-out" ]]
}

@test "refuses --index together with --date" {
  bats_run_zsh "job-run-read --name scan --index 1 --date '2026-01-01 10:00:00'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--index and --date exclude each other"* ]]
}

@test "gives null output for a run with no saved files" {
  bats_run_zsh "job-run-read --name scan --index 2"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.exitCode' <<<"$output")" == "0" ]]
  [[ "$(jq --compact-output '[.stdout, .stderr]' <<<"$output")" == "[null,null]" ]]
}

@test "fails with a clear error for an unknown job" {
  bats_run_zsh "job-run-read --name missing"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *'job "missing" not found'* ]]
}

@test "fails with a clear error for an unknown run" {
  bats_run_zsh "job-run-read --name scan --index 9"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"run not found"* ]]

  bats_run_zsh "job-run-read --name scan --date '2020-01-01 00:00:00'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"run not found"* ]]
}

@test "fails when the name is missing" {
  bats_run_zsh "job-run-read"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--name is required"* ]]
}

@test "finds the last run of a job under hostile options" {
  bats_run_zsh "job-run-read --name scan"
  local expected="$output"

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-run-read --name scan; [[ -o bare_glob_qual ]] && echo on || echo off"
  [[ "$status" -eq 0 ]]
  [[ "${output##*$'\n'}" == "off" ]]
  output="${output%$'\n'off}"
  [[ "$(jq --raw-output '.start' <<<"$output")" == "2026-01-03 10:00:00" ]]
  [[ "$output" == "$expected" ]]
}
