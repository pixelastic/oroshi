# Rm check: refuse the prompt of Claude Code's built-in rm check on a command Solkan allows
# That check prompts for commands it cannot read, even when they delete nothing
# Temporary workaround, delete it once the upstream issues are fixed:
# - https://github.com/anthropics/claude-code/issues/119764
# - https://github.com/anthropics/claude-code/issues/119888
# - https://github.com/anthropics/claude-code/issues/104925
# - https://github.com/anthropics/claude-code/issues/112025
# Usage:
# $ source lib/rm-check.zsh
# $ hookInit
# $ rmCheckAnswer  # deny JSON when Solkan allows the command, nothing otherwise

source "${0:A:h}/input.zsh"
source "${0:A:h}/solkan.zsh"

RM_CHECK_GUIDANCE="Claude Code's built-in check could not be sure it read this command.
If the command deletes nothing, resend it in plain syntax that both bash and zsh read.
If it deletes or empties anything, do not resend it: ask the user."

# Print the PermissionRequest answer for the command of the hook input
# Prints a deny with the guidance when Solkan allows the command
# Prints nothing when Solkan rejects or fails, or without a command, so the prompt stays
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

  jo -d. \
    hookSpecificOutput.hookEventName="PermissionRequest" \
    hookSpecificOutput.decision.behavior="deny" \
    hookSpecificOutput.decision.message="$RM_CHECK_GUIDANCE"
}
