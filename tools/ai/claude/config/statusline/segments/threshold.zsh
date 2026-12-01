# Statusline threshold helper: the color of a metric, from the thresholds of that metric
# Gray below the low threshold, then white from low, yellow from medium and red from high
# Thresholds of the cost (dollars), messages and tokens metrics, tuned here
# Usage:
# $ getThresholdColor 80 50 75 100  # REPLY is the yellow color code
COST_LOW=2.5
COST_MEDIUM=3.75
COST_HIGH=5

MESSAGES_LOW=50
MESSAGES_MEDIUM=75
MESSAGES_HIGH=100

TOKENS_LOW=75000
TOKENS_MEDIUM=112500
TOKENS_HIGH=150000

function getThresholdColor() {
  local value="$1"
  local low="$2"
  local medium="$3"
  local high="$4"

  colors-load-definitions

  REPLY=$COLORS[claude-threshold-normal]
  ((value >= low)) && REPLY=$COLORS[claude-threshold-low]
  ((value >= medium)) && REPLY=$COLORS[claude-threshold-medium]
  ((value >= high)) && REPLY=$COLORS[claude-threshold-high]

  # A false comparison above must not fail the caller
  return 0
}
