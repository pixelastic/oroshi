# Statusline sub-agent segment: one colorized dot per sub-agent of a Claude session
# Reads the sub-agents from statusline/state.json in the session directory
# REPLY is empty when the file is missing, invalid, or has no sub-agents
# Usage:
# $ getSubagentSegment abc-123  # REPLY holds the dots for session abc-123
source "$OROSHI_ROOT/tools/ai/claude/config/__lib/sessionDirectory.zsh"

function getSubagentSegment() {
  source help-check || return 0
  local sessionId="$1"

  REPLY=""

  icons-load-definitions
  colors-load-definitions

  local sessionDirectory="$(sessionDirectory "$sessionId")"

  # No session: no sub-agents to show
  [[ "$sessionDirectory" == "" ]] && return 0

  local stateFile="${sessionDirectory}/statusline/state.json"

  # Missing or invalid state file: no sub-agents to show
  [[ ! -f "$stateFile" ]] && return 0
  ! json-is-valid --input "$stateFile" && return 0

  # Pick one "status▮color key" line per sub-agent.
  # A pending sub-agent uses claude-spinoff-subagent-pending.
  # A running review sub-agent uses its review color.
  # Special review subagents are given specific colors
  local colorKeys="$(jq --raw-output '
    .subagents // [] | .[]
    | (.description // "" | ascii_downcase) as $description
    | .status + "▮" + (
      if .status != "running" then .status
      elif ($description | startswith("code review")) then "review-code"
      elif ($description | startswith("spec review")) then "review-spec"
      else "running"
      end)
  ' "$stateFile")"

  # No sub-agents: no dots
  [[ "$colorKeys" == "" ]] && return 0

  # One dot per sub-agent
  local dots=""
  local line
  for line in ${(f)colorKeys}; do
    local fields=(${(@ps/▮/)line})
    colorize --reply "$ICONS[claude-spinoff-subagent]" "claude-spinoff-subagent-${fields[2]}"
    # Only a running sub-agent blinks
    [[ "$fields[1]" == "running" ]] && blink --reply "$REPLY"
    dots+="$REPLY"
  done
  REPLY="$dots"
}
