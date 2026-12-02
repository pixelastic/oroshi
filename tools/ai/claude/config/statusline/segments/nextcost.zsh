# Statusline next cost segment: the estimated cost in dollars of the next message, in parentheses
# It counts the history only, not the content of the next message nor the output tokens
# The history is priced at the cache read price when the cache is warm, and at the cache write price (5-minute cache) otherwise
# A missing warm flag counts as cold, so the estimate leans high
# Nothing is rendered for an unknown model or without tokens, a missing hint beats a wrong one
# The model id is matched by prefix, so suffixes such as a date or "[1m]" are accepted
# Usage:
# $ getNextCostSegment claude-sonnet-5-5 84000 true   # REPLY is "(+0.017)"
# $ getNextCostSegment claude-sonnet-5-5 84000 false  # REPLY is "(+0.21)"
# $ getNextCostSegment claude-unknown-9 84000 true    # REPLY is empty

# Price per million tokens in dollars, as "cache read cache write", keyed on the model id
typeset -gA NEXT_COST_PRICES=(
  claude-fable-5-1   "0.25 12.5"
  claude-opus-5-5    "0.2 5"
  claude-sonnet-5-5  "0.2 2.5"
  claude-haiku-4-5   "0.1 1.25"
)

function getNextCostSegment() {
  local modelId="$1"
  local totalTokens="$2"
  local cacheWarm="$3"

  REPLY=""

  # Missing or non-numeric tokens, or no history to price
  [[ ! "$totalTokens" =~ ^[0-9]+$ ]] && return 0
  ((totalTokens <= 0)) && return 0

  # Find the prices of the model, by prefix
  local prices=""
  local knownId
  for knownId in ${(k)NEXT_COST_PRICES}; do
    [[ "$modelId" == "$knownId"* ]] && prices="$NEXT_COST_PRICES[$knownId]"
  done
  [[ "$prices" == "" ]] && return 0

  local priceFields=(${=prices})
  local price=$priceFields[2]
  [[ "$cacheWarm" == "true" ]] && price=$priceFields[1]

  colors-load-definitions

  # Three decimals, without trailing zeros
  local cost=$(printf "%.3f" $((totalTokens * price / 1000000)))
  cost="${cost%0}"
  cost="${cost%0}"
  cost="${cost%.}"
  REPLY="$(colorize "(+${cost})" $COLORS[claude-nextCost])"
}
