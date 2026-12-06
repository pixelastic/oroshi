# Custom Rule: zshLintRule_noShortFlags
# Detects short flags (-x) on command calls; prefer --long-form
# Allowlist: __data/short-flags-allowlist.txt, one entry per line:
# - command:-x permits one flag of a command
# - command permits every short flag of a command
# Rule Output: file▮noShortFlags▮error▮line▮message
: "${_zshLintShortFlagsAllowlist:=${0:A:h}/__data/short-flags-allowlist.txt}"

function zshLintRule_noShortFlags() {
  setopt local_options extended_glob
  local code='noShortFlags'

  local file="$1"
  local content="$(<"$file")"
  local allowlist=(${(f)"$(grep --invert-match '^#' "$_zshLintShortFlagsAllowlist")"})
  # Test operators (-f, -z...) are not command flags
  local testCommands=('[' '[[' '((')
  local leadingKeywords=('!' 'if' 'elif' 'while' 'until' 'then' 'do' 'else' 'time')
  local newline=$'\n'
  local lineno=0
  local line
  local segment
  local word
  local letter

  for line in "${(@f)content}"; do
    (( ++lineno ))
    [[ "$line" =~ ^[[:space:]]*'#' ]] && continue

    # Quoted strings are not command arguments
    local stripped="${line//\'[^\']#\'/}"
    stripped="${stripped//\"[^\"]#\"/}"
    # Trailing comments are prose, not command arguments
    stripped="${stripped%% \#*}"
    # Test expressions hold operators (-eq, -f), even after && or ||
    stripped="${stripped//\[\[ (*~*' ]]'*) \]\]/[[ ]]}"
    # Arithmetic holds operators, not command calls
    stripped="${stripped//\$\(\([^\)]#\)\)/}"
    # Array items are values, not command arguments
    stripped="${stripped//[A-Za-z_]##=\([^\)]#\)/}"

    # One command call per segment
    local separated="${stripped//(\&\&|\|\||\||\;|\$\(|\()/$newline}"
    local segments=("${(@f)separated}")
    for segment in "${segments[@]}"; do
      local words=(${=segment})
      # Keywords prefix a command but are not the command
      # Env assignments (TZ=UTC cmd) prefix a command but are not the command
      while (( ${leadingKeywords[(Ie)${words[1]}]} )) || [[ "${words[1]}" == [A-Za-z_]*=* ]]; do
        words=("${(@)words[2,-1]}")
      done
      local commandName="${words[1]}"
      # Test operators are not command flags
      (( ${testCommands[(Ie)$commandName]} )) && continue

      # Whole command is permitted
      (( ${allowlist[(Ie)${commandName}]} )) && continue

      for word in "${(@)words[2,-1]}"; do
        # Only short flags are in scope (not --, --long or -1)
        [[ ! "$word" =~ '^-([a-zA-Z]+)' ]] && continue
        # Grouped flags are checked letter by letter (-n5 is checked on n)
        local letters="${match[1]}"
        for letter in ${(s::)letters}; do
          # Flag is permitted for this command
          (( ${allowlist[(Ie)${commandName}:-${letter}]} )) && continue
          printf '%s%s%s%serror%s%d%s%s\n' \
            "$file" "$_SEP" "$code" "$_SEP" "$_SEP" "$lineno" "$_SEP" \
            "Prefer long form over ${commandName} -${letter}"
        done
      done
    done
  done
}
