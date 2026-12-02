# Map a Download URL to the engine that fetches it
# Sourced by helpers, never called from the shell. Its functions are private: their names start with __dl.
# Usage:
# $ source router.zsh
# $ __dlRoute "https://www.scribd.com/document/123/Title"   # scribd
# $ __dlRoute "https://example.com/file.bin"                # wget
# $ __dlRoute "example.com/file.bin"                        # fails with a message
# Fails on a URL that does not start with http:// or https://

source "${${(%):-%x}:A:h}/url.zsh"

typeset -A ENGINE_BY_DOMAIN=(
  scribd.com scribd
  youtube.com youtube
  anyflip.com anyflip
)

# Print the name of the engine for a URL
function __dlRoute() {
  setopt local_options err_return

  local url="$1"

  # Stop on a URL without an http(s) scheme
  if [[ "$url" != http://* && "$url" != https://* ]]; then
    print -u 2 "Unsupported URL, expected http:// or https://: ${url%%[?#]*}"
    return 1
  fi

  local host="$(__dlUrlHost "$url")"
  local domain
  local engine
  for domain engine in ${(kv)ENGINE_BY_DOMAIN}; do
    # The domain itself, or any of its subdomains
    [[ "$host" != "$domain" && "$host" != *".$domain" ]] && continue
    echo "$engine"
    return 0
  done

  echo "wget"
}
