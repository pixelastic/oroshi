# Statusline sub-agent segment: a marker where the subagent-status mod draws the sub-agent icons
# The script knows nothing about the sub-agents: the mod reads them live from Claude Code
# Usage:
# $ getSubagentSegment  # REPLY holds the marker
function getSubagentSegment() {
  source help-check || return 0

  REPLY=$'\u2042'
}
