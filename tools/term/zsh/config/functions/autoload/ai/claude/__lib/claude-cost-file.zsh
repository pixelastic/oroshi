# Atomic file write of the Claude cost files
# The content goes to a temporary file next to the target, then replaces it by a rename, so a reader never sees half a file
# Usage:
# $ jo total=15 | __claude-cost-file-write $OROSHI_FOLDER_STATE/claude/cost/2026-12.json

# Write stdin to the target file, creating its folder
function __claude-cost-file-write() {
  local target="$1"

  # Same folder as the target, so the rename stays on one filesystem
  local temporary="$target.$$.tmp"
  mkdir --parents "${target:h}"
  cat >"$temporary"
  mv --force "$temporary" "$target"
}
