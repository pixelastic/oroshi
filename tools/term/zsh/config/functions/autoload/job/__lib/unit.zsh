# Build the systemd units of a job: where they live and what they contain
# Sourced by helpers, never called from the shell.
# Usage:
# $ source unit.zsh
# $ job-unit-folder   # ~/.config/systemd/user
# $ job-unit-build timer --name scan --date "2026-12-01 09:30" --script /path/scan.sh
# $ job-unit-build timer --name scan --date "2026-12-01 09:30" --script /path/scan.sh --weekly
# $ job-unit-build service --name scan --date "2026-12-01 09:30" --script /path/scan.sh
# $ job-unit-build service --name scan --date "2026-12-01 09:30" --script /path/scan.sh --debug
# job-unit-build only prints, so a caller decides where to write it
# The timer wakes the machine from suspend, and never catches up a missed run
# The service runs the script from the folder of the script, through job-run
# A recurrence flag makes the timer repeat from the time, weekday or day of the date

# Print the folder where systemd reads the user units
function job-unit-folder() {
  setopt local_options err_return

  echo "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
}

# Print the text of the timer or the service unit of a job
function job-unit-build() {
  setopt local_options err_return

  zparseopts -E -D \
    -name:=flagName \
    -date:=flagDate \
    -script:=flagScript \
    -daily=flagDaily \
    -weekly=flagWeekly \
    -monthly=flagMonthly \
    -debug=flagDebug

  local kind="$1"
  local name=${flagName[2]}
  local date=${flagDate[2]}
  local script=${flagScript[2]}
  local isDaily=${#flagDaily}
  local isWeekly=${#flagWeekly}
  local isMonthly=${#flagMonthly}
  local isDebug=${#flagDebug}

  local unitName="oroshi-job-${name}"

  # A one-shot fires at its full date, a recurring job at the part of the date that repeats
  local calendar="${date}:00"
  [[ $isDaily == 1 ]] && calendar="*-*-* ${date[12,16]}:00"
  [[ $isWeekly == 1 ]] && calendar="$(LC_ALL=C date --date "$date" +%a) *-*-* ${date[12,16]}:00"
  [[ $isMonthly == 1 ]] && calendar="*-*-${date[9,10]} ${date[12,16]}:00"

  if [[ "$kind" == "timer" ]]; then
    cat <<EOF
[Unit]
Description=Oroshi job ${name}

[Timer]
OnCalendar=${calendar}
WakeSystem=true
Persistent=false
Unit=${unitName}.service

[Install]
WantedBy=timers.target
EOF
    return 0
  fi

  # Anything other than a timer or a service has no unit text
  [[ "$kind" != "service" ]] && return 1

  local debugLine=""
  [[ $isDebug == 1 ]] && debugLine="Environment=OROSHI_JOB_DEBUG=1"

  cat <<EOF
[Unit]
Description=Oroshi job ${name}

[Service]
Type=oneshot
WorkingDirectory=${script:h}
ExecStart=%h/.oroshi/scripts/bin/bin-zsh job-run --name ${name} --script "${script}"
EOF
  [[ "$debugLine" != "" ]] && echo "$debugLine"
  return 0
}

# Print the next run of a recurring calendar, as YYYY-MM-DD HH:MM
# It reads the three shapes job-unit-build writes, so it needs no systemd-analyze
# Usage:
# $ job-unit-next-run '*-*-* 03:04:00'       # Daily
# $ job-unit-next-run 'Mon *-*-* 03:04:00'   # Weekly
# $ job-unit-next-run '*-*-15 03:04:00'      # Monthly
function job-unit-next-run() {
  setopt local_options err_return

  local calendar="$1"
  local time="${calendar[-8,-4]}"
  local now=$(date +%s)

  # The first match in the future wins
  local day
  local candidate
  if [[ "$calendar" == "*-*-"[0-9]* ]]; then
    # Months that lack the day are skipped, because date rolls them over to the next month
    local dayOfMonth="${calendar[5,6]}"
    local month
    for offset in {0..13}; do
      month="$(date --date "$(date +%Y-%m-01) +${offset} months" +%Y-%m)"
      candidate="${month}-${dayOfMonth} ${time}"
      [[ "$(date --date "$candidate" +"%Y-%m-%d %H:%M" 2>/dev/null)" != "$candidate" ]] && continue
      [[ $(date --date "$candidate" +%s) -gt $now ]] && break
      candidate=""
    done
    echo "$candidate"
    return 0
  fi

  local weekday="${calendar[1,3]}"
  for offset in {0..7}; do
    day="$(date --date "+${offset} days" +%Y-%m-%d)"
    candidate="${day} ${time}"
    [[ $(date --date "$candidate" +%s) -le $now ]] && continue
    [[ "$calendar" == "*-*-* "* ]] && break
    [[ "$(LC_ALL=C date --date "$day" +%a)" == "$weekday" ]] && break
  done
  echo "$candidate"
}
