# Rm check: refuse the prompt of Claude Code's built-in rm check on a command Solkan allows
# That check prompts for commands it cannot read, even when they delete nothing
# A command running rm keeps the prompt
# So does any command after RM_CHECK_LIMIT refusals in the window, to stop a rewrite loop
# The hook appends every command Solkan allows to a JSON Lines journal
# Temporary workaround, delete it once the upstream issues are fixed:
# - https://github.com/anthropics/claude-code/issues/119764
# - https://github.com/anthropics/claude-code/issues/119888
# - https://github.com/anthropics/claude-code/issues/104925
# - https://github.com/anthropics/claude-code/issues/112025
# Usage:
# $ source lib/rm-check.zsh
# $ hookInit
# $ rmCheckAnswer  # deny JSON when Solkan allows the command, it runs no rm and the limit is not reached

source "${0:A:h}/input.zsh"
source "${0:A:h}/solkan.zsh"

RM_CHECK_GUIDANCE="Claude Code's built-in check could not be sure it read this command.
If the command deletes nothing, resend it in plain syntax that both bash and zsh read.
If it deletes or empties anything, do not resend it: ask the user."

RM_CHECK_JOURNAL="${OROSHI_FOLDER_STATE}/claude/rm-check.jsonl"

# At most this many refusals per session in the window
RM_CHECK_LIMIT=3
RM_CHECK_WINDOW_SECONDS=600

# Print the PermissionRequest answer for the command of the hook input
# Prints a deny with the guidance when Solkan allows the command, it runs no rm and the limit is not reached
# Prints nothing, so the prompt stays, in these cases:
# - the command runs rm
# - the session already has RM_CHECK_LIMIT refusals in the window
# - Solkan rejects the command or fails
# - the input has no command
# Journals the decision of every command Solkan allows
# Run after hookInit
# Usage:
# $ rmCheckAnswer  # {"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"deny",...}}}
function rmCheckAnswer() {
  local command="$(inputKeyRead '.tool_input.command')"

  # Invalid input or blank command: nothing to judge
  [[ "${command//[[:space:]]/}" == "" ]] && return 0

  # Judge the command as written, because token-saving rewrites do not matter for a refusal
  solkanEvaluate --skip-token-saving "$command"

  # A rejected or failed evaluation keeps the prompt
  [[ "$SOLKAN_VERDICT" != "allow" ]] && return 0

  local decision="deny"
  local -a rmCommands=(${(M)SOLKAN_ALLOWED:#(rm|*/rm)})
  [[ ${#rmCommands} -gt 0 ]] && decision="silent"
  [[ "$(rmCheckRecentDenyCount)" -ge $RM_CHECK_LIMIT ]] && decision="silent"

  rmCheckJournal "$command" "$decision"

  # A command running rm, or one over the limit, keeps the prompt
  [[ "$decision" == "silent" ]] && return 0

  jo -d. \
    hookSpecificOutput.hookEventName="PermissionRequest" \
    hookSpecificOutput.decision.behavior="deny" \
    hookSpecificOutput.decision.message="$RM_CHECK_GUIDANCE"
}

# Print how many refusals of the session the journal holds for the window
# Ignores malformed lines, and prints 0 without a journal
# Run after hookInit
# Usage:
# $ rmCheckRecentDenyCount  # 2
function rmCheckRecentDenyCount() {
  local since=$(($(date +%s) - RM_CHECK_WINDOW_SECONDS))

  # One date call converts every refusal date to seconds, and skips the unreadable ones
  local -a denyTimes=(${(f)"$(
    jq \
      --raw-input \
      --raw-output \
      --arg sessionId "$CLAUDE_SESSION_ID" \
      'fromjson? | select(.sessionId? == $sessionId and .decision? == "deny") | .date | strings' \
      "$RM_CHECK_JOURNAL" 2>/dev/null \
      | date --file=- +%s 2>/dev/null
  )"})

  local count=0
  local denyTime
  for denyTime in $denyTimes; do
    ((denyTime > since)) && ((count++))
  done

  print -r -- $count
}

# Append one command and the decision taken on it to the journal
# Ignores a write failure, so the journal never changes the hook answer
# Run after hookInit
# Usage:
# $ rmCheckJournal "echo hello" deny  # {"date":"2026-01-31T12:00:00+01:00",...,"decision":"deny"}
function rmCheckJournal() {
  local command="$1"
  local decision="$2"

  {
    mkdir --parents "${RM_CHECK_JOURNAL:h}"
    jq \
      --null-input \
      --compact-output \
      --arg date "$(date --iso-8601=seconds)" \
      --arg sessionId "$CLAUDE_SESSION_ID" \
      --arg agentId "$(inputKeyRead '.agent_id')" \
      --arg cwd "$CLAUDE_CWD" \
      --arg command "$command" \
      --arg decision "$decision" \
      '$ARGS.named' >>"$RM_CHECK_JOURNAL"
  } 2>/dev/null
}
