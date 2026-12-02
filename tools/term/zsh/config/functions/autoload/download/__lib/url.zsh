# Read the parts of a Download URL
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source url.zsh
# $ __dlUrlHost "https://www.example.com:8080/a/file.bin?token=x"   # www.example.com
# $ __dlUrlFilename "https://example.com/a/my%20file.bin?token=x"   # my file.bin
# The filename never holds the query string, because it can hold a token

# Print the host of a URL, in lowercase, without port
function __dlUrlHost() {
  setopt local_options err_return

  local host="${1#*://}"
  host="${host%%[/?#]*}"
  host="${host##*@}"
  echo "${(L)host%%:*}"
}

# Print the last path segment of a URL, decoded like wget names the file
function __dlUrlFilename() {
  setopt local_options err_return

  local name="${1%%[?#]*}"
  name="${name##*/}"
  printf '%b\n' "${name//\%/\\x}"
}
