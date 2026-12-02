# Month file of the Claude cost: the total of the session files of a month
# Usage:
# $ __claude-cost-month-write 2026-12  # Writes ~/.local/state/claude/cost/2026-12.json
setopt local_options bare_glob_qual

# Write the month file, summing the session files of the month folder
function __claude-cost-month-write() {
  local month="$1"
  local costDirectory="${CLAUDE_COST_DIR:-$HOME/.local/state/claude/cost}"
  local sessionFiles=("$costDirectory/sessions/${month[1,4]}/${month[6,7]}"/*/*.json(N))

  # Without session files, jq would wait on stdin
  local total=0
  [[ ${#sessionFiles} -gt 0 ]] && total="$(
    jq \
      --null-input \
      '[inputs.cost] | add | . * 100 | round / 100' \
      $sessionFiles
  )"

  mkdir -p "$costDirectory"
  jo total="$total" >"$costDirectory/$month.json"
}
