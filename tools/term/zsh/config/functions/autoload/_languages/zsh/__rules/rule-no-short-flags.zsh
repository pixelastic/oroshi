# Custom Rule: zshLintRule_noShortFlags
# Detects short flags (-x) on command calls; prefer --long-form
# Allowlist: __data/short-flags-allowlist.txt, one command:-x pair per line
# Rule Output: file▮noShortFlags▮error▮line▮message
_zshLintShortFlagsAllowlist="${0:A:h}/__data/short-flags-allowlist.txt"

function zshLintRule_noShortFlags() {
  setopt local_options extended_glob
  local code='noShortFlags'

  local file="$1"
  local content="$(<"$file")"
  local allowlist=(${(f)"$(grep --invert-match '^#' "$_zshLintShortFlagsAllowlist")"})
  # Test operators (-f, -z...) are not command flags
  local testCommands=('[' '[[' '((')
  local newline=$'\n'
  local lineno=0
  local line
  local segment
  local word

  for line in "${(@f)content}"; do
    (( ++lineno ))
    [[ "$line" =~ ^[[:space:]]*'#' ]] && continue

    # Quoted strings are not command arguments
    local stripped="${line//\'[^\']#\'/}"
    stripped="${stripped//\"[^\"]#\"/}"

    # One command call per segment
    local separated="${stripped//(\&\&|\|\||\||\;|\$\(|\()/$newline}"
    local segments=("${(@f)separated}")
    for segment in "${segments[@]}"; do
      local words=(${=segment})
      local commandName="${words[1]}"
      # Test operators are not command flags
      (( ${testCommands[(Ie)$commandName]} )) && continue

      for word in "${(@)words[2,-1]}"; do
        # Only single-letter flags are in scope
        [[ ! "$word" =~ '^-[a-zA-Z]$' ]] && continue
        # Flag is permitted for this command
        (( ${allowlist[(Ie)${commandName}:${word}]} )) && continue
        printf '%s%s%s%serror%s%d%s%s\n' \
          "$file" "$_SEP" "$code" "$_SEP" "$_SEP" "$lineno" "$_SEP" \
          "Prefer long form over ${commandName} ${word}"
      done
    done
  done
}
