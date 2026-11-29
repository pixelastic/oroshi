# Render a Mermaid file into a themed svg
# Usage:
# $ mmd-to-svg <input> <output>
function mmd-to-svg() {
  node "${functions_source[$0]:A:h}/mmd2svg.js" "$1" "$2"
}
