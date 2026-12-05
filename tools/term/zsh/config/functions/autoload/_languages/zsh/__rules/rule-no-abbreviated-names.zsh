# Custom Rule: zshLintRule_noAbbreviatedNames
# Detects abbreviated variable names (batDir); prefer the full word (batDirectory)
# Checks local, typeset, readonly, assignments and for loop variables
# Abbreviations: __data/abbreviations.txt, one entry per line:
# - suffix Dir Directory matches after a lowercase letter, before an uppercase letter or the end
# - prefix abs absolute matches at the start, before an uppercase letter
# Rule Output: file▮noAbbreviatedNames▮error▮line▮message
: "${_zshLintAbbreviationsFile:=${0:A:h}/__data/abbreviations.txt}"

function zshLintRule_noAbbreviatedNames() {
  local code='noAbbreviatedNames'

  local file="$1"
  local content="$(<"$file")"
  local entries=(${(f)"$(grep --invert-match '^#' "$_zshLintAbbreviationsFile")"})
  local declarationCommands=('local' 'typeset' 'readonly')
  local lineno=0
  local line
  local entry
  local word
  local words
  local names
  local name
  local expanded
  local pattern
  local before
  local after

  for line in "${(@f)content}"; do
    (( ++lineno ))
    # Comments are not declarations
    [[ "$line" =~ ^[[:space:]]*'#' ]] && continue

    # Values are not names
    local stripped="${line//\'[^\']#\'/}"
    stripped="${stripped//\"[^\"]#\"/}"
    stripped="${stripped//\([^\)]#\)/}"

    words=(${=stripped})
    names=()
    (( ${declarationCommands[(Ie)${words[1]}]} )) && names=("${(@)words[2,-1]}")
    [[ "${words[1]}" == 'for' ]] && names=("${words[2]}")
    [[ "${words[1]}" =~ '^[A-Za-z_][A-Za-z0-9_]*\+?=' ]] && names=("${words[1]}")

    for word in "${names[@]}"; do
      # Only identifiers are names (not flags or values)
      name="${word%%=*}"
      [[ ! "$name" =~ '^[A-Za-z_][A-Za-z0-9_]*$' ]] && continue

      expanded="$name"
      for entry in "${entries[@]}"; do
        local fields=(${=entry})
        pattern="^${fields[2]}([A-Z])"
        [[ "${fields[1]}" == 'suffix' ]] && pattern="([a-z])${fields[2]}([A-Z]|$)"
        while [[ "$expanded" =~ $pattern ]]; do
          # A prefix keeps the letter after it, a suffix keeps the letters around it
          before="${match[1]}"
          after="${match[2]}"
          if [[ "${fields[1]}" == 'prefix' ]]; then
            before=''
            after="${match[1]}"
          fi
          expanded="${expanded[1,MBEGIN-1]}${before}${fields[3]}${after}${expanded[MEND+1,-1]}"
        done
      done
      # No abbreviation matched
      [[ "$expanded" == "$name" ]] && continue

      printf '%s%s%s%serror%s%d%s%s\n' \
        "$file" "$_SEP" "$code" "$_SEP" "$_SEP" "$lineno" "$_SEP" \
        "Use \"${expanded}\" instead of \"${name}\""
    done
  done
}
