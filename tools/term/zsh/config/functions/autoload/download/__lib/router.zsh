# Map a Download URL to the engine that fetches it
# Sourced by helpers, never called from the shell.
# Usage:
# $ source router.zsh
# $ dl-route "https://www.scribd.com/document/123/Title"   # scribd
# $ dl-route "https://example.com/file.bin"                # wget
# $ dl-route "example.com/file.bin"                        # fails with a message
# Fails on a URL that does not start with http:// or https://

source "${${(%):-%x}:A:h}/url.zsh"

typeset -A ENGINE_BY_DOMAIN=(
  scribd.com scribd
  youtube.com youtube
  anyflip.com anyflip
)

# Print the name of the engine for a URL
function dl-route() {
  setopt local_options err_return

  local url="$1"

  # Stop on a URL without an http(s) scheme
  if [[ "$url" != http://* && "$url" != https://* ]]; then
    print -u 2 "Unsupported URL, expected http:// or https://: ${url%%[?#]*}"
    return 1
  fi

  local host="$(dl-url-host "$url")"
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
