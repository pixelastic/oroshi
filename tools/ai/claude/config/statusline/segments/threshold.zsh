# Statusline threshold helper: the color of a metric, from the thresholds of that metric
# Gray below the low threshold, then white from low, yellow from medium and red from high
# Usage:
# $ getThresholdColor 80 50 75 100  # REPLY is the yellow color code
function getThresholdColor() {
  local value="$1"
  local low="$2"
  local medium="$3"
  local high="$4"

  colors-load-definitions

  REPLY=$COLORS[claude-contextNormal]
  ((value >= low)) && REPLY=$COLORS[claude-thresholdLow]
  ((value >= medium)) && REPLY=$COLORS[claude-thresholdMedium]
  ((value >= high)) && REPLY=$COLORS[claude-alert]

  # A false comparison above must not fail the caller
  return 0
}
