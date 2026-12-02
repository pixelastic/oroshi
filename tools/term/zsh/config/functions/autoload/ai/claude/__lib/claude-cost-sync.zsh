# Synchronization of the Claude cost files, shared by every session and every status line
# Debounced: nothing happens within 60 seconds of the last synchronization
# Locked: one synchronization at a time, a process that does not get the lock leaves at once
# Incremental: a session is recomputed only when one of its transcripts is newer than its session file
# Usage:
# $ __claude-cost-sync 2026-12  # Synchronizes the sessions of 2026-12 (and of the previous month when it has no data)
setopt local_options bare_glob_qual
zmodload zsh/datetime
zmodload zsh/mathfunc
zmodload zsh/system

source "${0:A:h}/claude-cost-file.zsh"
source "${0:A:h}/claude-cost-session.zsh"
source "${0:A:h}/claude-cost-month.zsh"

DEBOUNCE_SECONDS=60

# Merge a numeric field into the state file
# Usage: __claude-cost-sync-state-write lastSyncAt 1796241949
function __claude-cost-sync-state-write() {
  local costDirectory="${CLAUDE_COST_DIR:-$HOME/.local/state/claude/cost}"
  local stateFile="$costDirectory/state.json"

  local state="{}"
  [[ -f "$stateFile" ]] && state="$(<"$stateFile")"
  jq \
    --null-input \
    --compact-output \
    --arg field "$1" \
    --argjson value "$2" \
    --argjson state "$state" \
    '$state + {($field): $value}' \
    | __claude-cost-file-write "$stateFile"
}

# Succeed when the last synchronization is less than 60 seconds old
function __claude-cost-sync-is-recent() {
  local costDirectory="${CLAUDE_COST_DIR:-$HOME/.local/state/claude/cost}"
  local stateFile="$costDirectory/state.json"

  # Never synchronized
  [[ ! -f "$stateFile" ]] && return 1

  local lastSyncAt="$(jq --raw-output '.lastSyncAt // 0' "$stateFile")"
  (( EPOCHSECONDS - lastSyncAt < DEBOUNCE_SECONDS ))
}

# Synchronize the session files and the month file of a month
function __claude-cost-sync() {
  local month="$1"
  local costDirectory="${CLAUDE_COST_DIR:-$HOME/.local/state/claude/cost}"
  local projectsDirectory="${CLAUDE_PROJECTS_DIR:-$HOME/.claude/projects}"

  # Another synchronization ran less than a minute ago
  __claude-cost-sync-is-recent && return 0

  # zsystem flock locks an existing file only
  mkdir -p "$costDirectory"
  touch "$costDirectory/sync.lock"

  # No waiting for the lock: its holder is already synchronizing
  local lockFd
  zsystem flock -t 0 -f lockFd "$costDirectory/sync.lock" 2>/dev/null || return 0

  {
    # The holder of the lock before us may have just finished
    __claude-cost-sync-is-recent && return 0

    local startedAt=$EPOCHREALTIME
    __claude-cost-sync-state-write lastSyncAt $EPOCHSECONDS

    # Without data for the previous month, its transcripts are read too, once
    local previousMonth="$(date --utc --date="${month}-01 -1 month" +%Y-%m)"
    local scanSince="$month"
    [[ ! -f "$costDirectory/$previousMonth.json" && ! -d "$costDirectory/sessions/${previousMonth[1,4]}/${previousMonth[6,7]}" ]] && scanSince="$previousMonth"

    # Transcripts changed since the 1st of the scanned month: main transcripts are at depth 2, subagents deeper
    local transcripts="$(
      fd \
        --type file \
        --extension jsonl \
        --max-depth 2 \
        --changed-within "${scanSince}-01T00:00:00Z" \
        . \
        "$projectsDirectory"
    )"
    local transcript
    for transcript in ${(f)transcripts}; do
      __claude-cost-session-is-fresh "$transcript" && continue
      __claude-cost-session-write "$transcript" >/dev/null
    done
    __claude-cost-month-write "$month"

    local durationMs=$(( rint((EPOCHREALTIME - startedAt) * 1000) ))
    __claude-cost-sync-state-write lastSyncDurationMs $durationMs
    } always {
    exec {lockFd}>&-
  }
}
