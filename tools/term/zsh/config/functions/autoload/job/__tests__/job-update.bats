bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Units and state go in sandbox folders, never in the real ones
  bats_mock_env XDG_CONFIG_HOME "$BATS_TMP_DIR/config"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  UNIT_FOLDER="$BATS_TMP_DIR/config/systemd/user"

  # systemctl remembers whether the timer is enabled as a wants link, like systemd, so no real timer ever starts
  systemctl() {
    case "$2" in
      enable) mkdir -p "$BATS_TMP_DIR/config/systemd/user/timers.target.wants" && touch "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4" ;;
      disable) rm -f "$BATS_TMP_DIR/config/systemd/user/timers.target.wants/$4" ;;
    esac
    return 0
  }

  # The sandbox script path is longer than the default 80 columns of the table
  terminal-width() {
    REPLY=300
    [[ "$1" != "--reply" ]] && echo 300
    return 0
  }
  # job-run ends by checking the idle session. It is active here, so the machine never suspends
  loginctl() { echo no; }
  bats_mock systemctl terminal-width loginctl

  mkdir -p "$BATS_TMP_DIR/scripts"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/scan.sh"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/other.sh"
  printf '#!/usr/bin/env zsh\n' >"$BATS_TMP_DIR/scripts/plain.sh"
  chmod +x "$BATS_TMP_DIR/scripts/scan.sh" "$BATS_TMP_DIR/scripts/other.sh"
}

@test "changes the date of a scheduled job" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --date '2099-05-06 07:08'"
  [[ "$status" -eq 0 ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "scheduled" ]]
  [[ "$(jq --raw-output '.[0].nextRun' <<<"$output")" == "2099-05-06 07:08" ]]
}

@test "changes the script of a job" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --script $BATS_TMP_DIR/scripts/other.sh"
  [[ "$status" -eq 0 ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].script' <<<"$output")" == "$BATS_TMP_DIR/scripts/other.sh" ]]
  [[ "$(jq --raw-output '.[0].nextRun' <<<"$output")" == "2099-01-02 03:04" ]]
}

@test "keeps old script paths in earlier history lines" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-run --name scan --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --script $BATS_TMP_DIR/scripts/other.sh"
  [[ "$(jq --raw-output '.script' "$BATS_TMP_DIR/state/jobs/history.jsonl")" == "$BATS_TMP_DIR/scripts/scan.sh" ]]
}

@test "brings an expired job back to scheduled with a future date" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  sed --in-place "s/2099-01-02/2020-01-02/" "$UNIT_FOLDER/oroshi-job-scan.timer"
  bats_run_zsh "job-update --name scan --date '2099-05-06 07:08'"
  [[ "$status" -eq 0 ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "scheduled" ]]
  [[ "$(jq --raw-output '.[0].nextRun' <<<"$output")" == "2099-05-06 07:08" ]]
}

@test "keeps a paused job paused after an update" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-pause scan"
  bats_run_zsh "job-update --name scan --date '2099-05-06 07:08'"
  [[ "$status" -eq 0 ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "paused" ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.timer")" == *"2099-05-06 07:08:00"* ]]
}

@test "turns a recurring job into a one-shot with --once" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh --weekly"
  bats_run_zsh "job-update --name scan --once"
  [[ "$status" -eq 0 ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].type' <<<"$output")" == "one-shot" ]]
  [[ "$(jq --raw-output '.[0].state' <<<"$output")" == "scheduled" ]]
}

@test "turns a one-shot into a weekly job" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --weekly"
  [[ "$status" -eq 0 ]]
  bats_run_zsh "job-list scan --json"
  [[ "$(jq --raw-output '.[0].type' <<<"$output")" == "recurring" ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.timer")" == *"OnCalendar=Fri *-*-* 03:04:00"* ]]
}

@test "keeps the recurrence when only the date changes" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh --daily"
  bats_run_zsh "job-update --name scan --date '2099-01-02 10:30'"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.timer")" == *"OnCalendar=*-*-* 10:30:00"* ]]
}

@test "keeps the schedule of a recurring job when only the script changes" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh --monthly"
  bats_run_zsh "job-update --name scan --script $BATS_TMP_DIR/scripts/other.sh"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.timer")" == *"OnCalendar=*-*-02 03:04:00"* ]]
}

@test "turns debug on and off" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --debug"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.service")" == *"Environment=OROSHI_JOB_DEBUG=1"* ]]
  bats_run_zsh "job-update --name scan --no-debug"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.service")" != *"OROSHI_JOB_DEBUG"* ]]
}

@test "keeps debug on when another flag changes" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh --debug"
  bats_run_zsh "job-update --name scan --date '2099-05-06 07:08'"
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.service")" == *"Environment=OROSHI_JOB_DEBUG=1"* ]]
}

@test "refuses an update with no flag" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"at least one flag"* ]]
}

@test "refuses two recurrence flags" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --daily --weekly"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"only one of"* ]]
}

@test "refuses --once with a recurrence flag" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --once --daily"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"only one of"* ]]
}

@test "refuses --debug with --no-debug" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --debug --no-debug"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"exclude each other"* ]]
}

@test "refuses a new script that is not executable" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --script $BATS_TMP_DIR/scripts/plain.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not executable"* ]]
}

@test "refuses a new script that does not exist" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --script $BATS_TMP_DIR/scripts/missing.sh"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "refuses a badly formatted date" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --date tomorrow"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"YYYY-MM-DD HH:MM"* ]]
}

@test "refuses a date that does not exist" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --date '2099-02-31 03:04'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"does not exist"* ]]
}

@test "refuses a past date for a one-shot" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name scan --date '2020-01-02 03:04'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"in the past"* ]]
}

@test "leaves the units unchanged after a refusal" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  local before="$(<"$UNIT_FOLDER/oroshi-job-scan.timer")"
  bats_run_zsh "job-update --name scan --date '2020-01-02 03:04'"
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.timer")" == "$before" ]]
}

@test "fails with a clear error for an unknown job" {
  bats_run_zsh "job-update --name missing --date '2099-05-06 07:08'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "fails when no name is given" {
  bats_run_zsh "job-update --date '2099-05-06 07:08'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"--name is required"* ]]
}

@test "updates a job under hostile options like under default options" {
  bats_run_zsh "job-add --name scan --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-add --name other --date '2099-01-02 03:04' --script $BATS_TMP_DIR/scripts/scan.sh"
  bats_run_zsh "job-update --name other --date '2099-05-06 07:08'"

  bats_run_zsh "setopt NO_EXTENDED_GLOB NO_BARE_GLOB_QUAL; job-update --name scan --date '2099-05-06 07:08'; [[ -o bare_glob_qual ]] && echo on || echo off"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "off" ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.timer")" == *"2099-05-06 07:08:00"* ]]
  [[ "$(<"$UNIT_FOLDER/oroshi-job-scan.service")" == *"$BATS_TMP_DIR/scripts/scan.sh"* ]]
  # The units differ only by the job name, so the name is masked before the comparison
  [[ "$(sed 's/job[ -]scan/job NAME/; s/--name scan/--name NAME/' "$UNIT_FOLDER/oroshi-job-scan.timer")" == "$(sed 's/job[ -]other/job NAME/; s/--name other/--name NAME/' "$UNIT_FOLDER/oroshi-job-other.timer")" ]]
  [[ "$(sed 's/job[ -]scan/job NAME/; s/--name scan/--name NAME/' "$UNIT_FOLDER/oroshi-job-scan.service")" == "$(sed 's/job[ -]other/job NAME/; s/--name other/--name NAME/' "$UNIT_FOLDER/oroshi-job-other.service")" ]]
}
