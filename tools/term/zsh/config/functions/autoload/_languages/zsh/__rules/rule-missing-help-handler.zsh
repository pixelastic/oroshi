# Custom Rule: zshLintRule_missingHelpHandler
# Detects autoloaded functions that do not source helper-help-handler
# Rule Output: file▮missingHelpHandler▮error▮1▮message
function zshLintRule_missingHelpHandler() {
  local code='missingHelpHandler'
  local msg="missing 'source helper-help-handler || return 0' (add after the comment header)"

  local file="$1"
  local content="$(<"$file")"

  # Skip internal directories (__lib, __rules, __tests__, ...)
  [[ "$file" == */__*/* ]] && return 0

  # Only applies to autoloaded functions (files without shebang)
  local firstLine="${content%%$'\n'*}"
  [[ "$firstLine" =~ '^#!' ]] && return 0

  # Only applies to autoloaded functions
  is-zsh-autoload-function "$file"
  [[ "$REPLY" != "1" ]] && return 0

  # Pass if the handler is sourced on a non-comment line
  local line
  for line in "${(@f)content}"; do
    [[ "$line" =~ ^[[:space:]]*'#' ]] && continue
    [[ "$line" =~ 'source helper-help-handler' ]] && return 0
  done

  printf '%s%s%s%serror%s%d%s%s\n' \
    "$file" "$_SEP" "$code" "$_SEP" "$_SEP" 1 "$_SEP" "$msg"
}
