# Visible width of a statusline text, as Claude Code counts it
# Color codes count for nothing, and each nerd font glyph (private use area) counts as 2 columns
# Usage:
# $ getVisibleWidth "$text"  # REPLY is the number of columns
function getVisibleWidth() {
  setopt local_options extended_glob

  local visible="${1//$'\e'\[[0-9;]#m/}"
  local glyphs="${visible//[^$'\ue000'-$'\uf8ff'$'\U000f0000'-$'\U000fffff']/}"

  REPLY=$((${#visible} + ${#glyphs}))
}
