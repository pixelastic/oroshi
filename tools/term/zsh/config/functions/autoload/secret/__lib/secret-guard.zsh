# Stop the calling helper when the secret name is invalid or the identity unreadable
# Sourced by the secret-* helpers after secret-config.zsh, as `source ... || return 1`. Expects $name and $identityPath
# Names are limited to uppercase letters, digits and underscores, so they can never escape the secrets folder
setopt local_options extended_glob
if [[ "$name" != [A-Z0-9_]## ]]; then
  echoerr "Invalid secret name '$name', use uppercase letters, digits and underscores only"
  return 1
fi

if [[ ! -r "$identityPath" ]]; then
  echoerr "Cannot read the identity at $identityPath"
  return 1
fi
