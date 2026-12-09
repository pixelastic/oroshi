# Synchronization of the Claude cost files, shared by every session and every status line
# Debounced: nothing happens within 60 seconds of the last synchronization
# Locked: one synchronization at a time, a process that does not get the lock leaves at once
# Incremental: a session is recomputed only when one of its transcripts is newer than its session file
# Usage:
# $ __claude-cost-sync 2026-12            # Synchronizes the sessions of 2026-12 (and of the previous month when it has no data)
# $ __claude-cost-sync --rebuild 2026-12  # Rebuilds every session file and the month files of 2026-12 and of the previous month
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
  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"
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
# A rebuild (--rebuild as argument) has no debounce
function __claude-cost-sync-is-recent() {
  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"
  local stateFile="$costDirectory/state.json"

  # A rebuild always runs
  [[ "$1" == "--rebuild" ]] && return 1

  # Never synchronized
  [[ ! -f "$stateFile" ]] && return 1

  local lastSyncAt="$(jq --raw-output '.lastSyncAt // 0' "$stateFile")"
  (( EPOCHSECONDS - lastSyncAt < DEBOUNCE_SECONDS ))
}

# Synchronize the session files and the month file of a month
# --rebuild rereads every transcript and rewrites every file, without debounce, waiting for the lock
function __claude-cost-sync() {
  local flagRebuild
  zparseopts -E -D -- -rebuild=flagRebuild

  local isRebuild=${#flagRebuild}
  local month="$1"
  local costDirectory="${CLAUDE_COST_DIR:-$OROSHI_FOLDER_STATE/claude/cost}"
  local projectsDirectory="${CLAUDE_PROJECTS_DIR:-$HOME/.claude/projects}"

  # Another synchronization ran less than a minute ago
  __claude-cost-sync-is-recent $flagRebuild && return 0

  # zsystem flock locks an existing file only
  mkdir --parents "$costDirectory"
  touch "$costDirectory/sync.lock"

  # No waiting for the lock: its holder is already synchronizing. A rebuild waits for it
  local lockOptions=(-t 0)
  [[ $isRebuild == 1 ]] && lockOptions=()
  local lockFd
  zsystem flock $lockOptions -f lockFd "$costDirectory/sync.lock" 2>/dev/null || return 0

  {
    # The holder of the lock before us may have just finished
    __claude-cost-sync-is-recent $flagRebuild && return 0

    local startedAt=$EPOCHREALTIME
    __claude-cost-sync-state-write lastSyncAt $EPOCHSECONDS

    # Without data for the previous month, its transcripts are read too, once
    local previousMonth="$(date --utc --date="${month}-01 -1 month" +%Y-%m)"
    local scanSince="$month"
    [[ ! -f "$costDirectory/$previousMonth.json" && ! -d "$costDirectory/sessions/${previousMonth[1,4]}/${previousMonth[6,7]}" ]] && scanSince="$previousMonth"

    # Transcripts changed since the 1st of the scanned month, all of them for a rebuild
    # Main transcripts are at depth 2, subagents deeper
    local changedOptions=(--changed-within "${scanSince}-01T00:00:00Z")
    [[ $isRebuild == 1 ]] && changedOptions=()
    local transcripts="$(
      fd \
        --type file \
        --extension jsonl \
        --max-depth 2 \
        $changedOptions \
        . \
        "$projectsDirectory"
    )"
    local transcript
    for transcript in ${(f)transcripts}; do
      # A rebuild rewrites every session file
      if [[ $isRebuild == 0 ]]; then
        __claude-cost-session-is-fresh "$transcript" && continue
      fi
      __claude-cost-session-write "$transcript" >/dev/null
    done

    # A rebuild also rewrites the frozen previous month
    local monthOptions=()
    [[ $isRebuild == 1 ]] && monthOptions=(--force)
    __claude-cost-month-write $monthOptions "$month"

    local durationMs=$(( rint((EPOCHREALTIME - startedAt) * 1000) ))
    __claude-cost-sync-state-write lastSyncDurationMs $durationMs
    } always {
    exec {lockFd}>&-
  }
}
