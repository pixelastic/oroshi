# Custom Rule: zshLintRule_missingBareGlobQual
# Detects autoloaded functions (in $OROSHI_ROOT/tools/term/zsh/config/functions/autoload, no shebang, no .zsh extension) that use a glob qualifier like '*(N)' without 'setopt local_options bare_glob_qual'
# Claude Code starts zsh with NO_BARE_GLOB_QUAL, so the qualifier is read as a literal pattern
# Rule Output: file▮missingBareGlobQual▮error▮1▮message
function zshLintRule_missingBareGlobQual() {
  local code='missingBareGlobQual'
  local msg="autoloaded function uses a glob qualifier, add 'setopt local_options bare_glob_qual' (after the comment header)"

  # Glob qualifiers to detect: a '*' pattern followed by '(N)' or '(N.on)'
  # To detect more qualifiers, extend this regex (e.g. '(N[[:alnum:].]*|[./])')
  local qualifierRegex='\*[^[:space:]()]*\(N[[:alnum:].]*\)'

  local file="$1"
  local content="$(<"$file")"

  # Only applies to autoloaded functions (no shebang)
  local firstLine="${content%%$'\n'*}"
  [[ "$firstLine" =~ '^#!' ]] && return 0

  # Only applies to autoloaded functions
  is-zsh-autoload-function "$file"
  [[ "$REPLY" != "1" ]] && return 0

  local hasQualifier=0
  local line
  for line in "${(@f)content}"; do
    [[ "$line" =~ ^[[:space:]]*'#' ]] && continue

    # Pass if setopt bare_glob_qual is already present (not in a comment)
    [[ "$line" =~ 'setopt'[[:space:]].*'bare_glob_qual' ]] && return 0

    [[ "$line" =~ $qualifierRegex ]] && hasQualifier=1
  done

  # Nothing to enable if no glob qualifier is used
  [[ $hasQualifier == 0 ]] && return 0

  printf '%s%s%s%serror%s%d%s%s\n' \
    "$file" "$_SEP" "$code" "$_SEP" "$_SEP" 1 "$_SEP" "$msg"
}
