# Price of the tokens of a session, from the hardcoded price table
# Prices are in dollars per million tokens
# A model id is matched by prefix, so suffixes such as a date are accepted
# A model missing from the table, like the synthetic model, costs 0

# Price per million tokens in dollars, as "input output cacheRead cacheWrite5m cacheWrite1h", keyed on the model id
typeset -gA CLAUDE_COST_PRICES=(
  claude-sonnet-5-5  "2 10 0.2 2.5 4"
  claude-haiku-4-5   "1 5 0.1 1.25 2"
  claude-opus-5-5    "4 20 0.2 5 8"
  claude-fable-5-1   "10 50 0.25 12.5 20"
)

# Print the jq definitions shared by the pricing of one models object and of many session files
# They read the price table from the $prices variable
function __claude-cost-price-jq() {
  cat <<'EOF'
  # One price object per model id prefix, read from the "prefix input output ..." lines
  def priceList:
    $prices
    | split("\n")
    | map(select(. != "") | split(" "))
    | map({
        key: .[0],
        value: {
          input: (.[1] | tonumber),
          output: (.[2] | tonumber),
          cacheRead: (.[3] | tonumber),
          cacheWrite5m: (.[4] | tonumber),
          cacheWrite1h: (.[5] | tonumber)
        }
      });

  # Price of a model id, by prefix of the price list
  def priceOf($priceList; $model):
    $priceList | map(select(.key as $prefix | $model | startswith($prefix))) | .[0].value;

  # Cost of a models object: the tokens of each model times the price of the model
  def costOf($priceList):
    [
      to_entries[]
      | .key as $model
      | .value as $tokens
      | priceOf($priceList; $model) as $price
      | select($price != null)
      | (($tokens.input // 0) * $price.input)
        + (($tokens.output // 0) * $price.output)
        + (($tokens.cacheRead // 0) * $price.cacheRead)
        + (($tokens.cacheWrite5m // 0) * $price.cacheWrite5m)
        + (($tokens.cacheWrite1h // 0) * $price.cacheWrite1h)
    ]
    | (add // 0) / 1000000
    | . * 100 | round / 100;

  # Cost of the models object read on input
  def costOfModels:
    costOf(priceList);

  # Cost of the session files read as inputs, from their stored models
  def costOfSessions:
    priceList as $priceList
    | [inputs | (.models // {}) | costOf($priceList)]
    | add // 0
    | . * 100 | round / 100;
EOF
}

# Print the price table as "modelId input output ..." lines
function __claude-cost-price-table() {
  local modelId
  for modelId in ${(k)CLAUDE_COST_PRICES}; do
    print -r -- "$modelId $CLAUDE_COST_PRICES[$modelId]"
  done
}

# Print the cost in dollars, rounded to 2 decimals, of the models JSON read on stdin
# Usage:
# $ print '{"claude-sonnet-5-5":{"input":1000000,"output":0,"cacheRead":0,"cacheWrite5m":0,"cacheWrite1h":0}}' | __claude-cost-price  # 2
function __claude-cost-price() {
  jq \
    --arg prices "$(__claude-cost-price-table)" \
    "$(__claude-cost-price-jq) costOfModels"
}

# Print the cost in dollars, rounded to 2 decimals, of the session files given as arguments
# The cost is priced again from the stored tokens, so a change of the price table applies without rereading the transcripts
# Usage:
# $ __claude-cost-price-sessions $OROSHI_FOLDER_STATE/claude/cost/sessions/2026/12/*/*.json  # 15.5
function __claude-cost-price-sessions() {
  jq \
    --null-input \
    --arg prices "$(__claude-cost-price-table)" \
    "$(__claude-cost-price-jq) costOfSessions" \
    "$@"
}

# Print the model ids of the models JSON read on stdin that are missing from the price table, as a sorted JSON array
# The synthetic model is not reported: it is known and free
# Usage:
# $ print '{"claude-opus-5-5":{},"claude-unknown-9":{}}' | __claude-cost-price-unknown-models  # ["claude-unknown-9"]
function __claude-cost-price-unknown-models() {
  jq \
    --compact-output \
    --argjson prefixes "$(jo -a ${(k)CLAUDE_COST_PRICES})" \
  '
      [
        keys[]
        | select(. != "<synthetic>")
        | select(. as $model | $prefixes | any(. as $prefix | $model | startswith($prefix)) | not)
      ]
      | sort
    '
}
