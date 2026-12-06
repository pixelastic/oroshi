# Hook debug log: save a pretty-printed copy of the hook input, named after the calling hook
# Needs hookInit (lib/input.zsh) to have run: it logs CLAUDE_HOOK_INPUT
# Usage:
# $ source lib/log.zsh
# $ logInput bash     # writes ${OROSHI_FOLDER_CACHE}/claude/hooks/last-bash-input.json
# $ logInput monitor  # writes ${OROSHI_FOLDER_CACHE}/claude/hooks/last-monitor-input.json

# Save the hook input for debugging, creates the log directory first
# Usage:
# $ logInput bash     # last-bash-input.json
# $ logInput monitor  # last-monitor-input.json
function logInput() {
  source helper-help-handler || return 0
  local name="$1"
  local logDirectory="${OROSHI_FOLDER_CACHE}/claude/hooks"

  mkdir --parents "$logDirectory"
  jq '.' <<<"$CLAUDE_HOOK_INPUT" >"${logDirectory}/last-${name}-input.json"
}
