# Render an svg into a png
# Usage:
# $ svg-to-png <input> <output>
function svg-to-png() {
  rsvg-convert \
    --output "$2" \
    "$1"
}
