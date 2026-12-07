# Locations of the age identity and of the encrypted secrets
# Sourced by the secret-* helpers. Tests override both with environment variables
local identityPath="${OROSHI_SECRET_IDENTITY:-$HOME/.age/oroshi.key}"
local secretFolder="${OROSHI_SECRET_FOLDER:-$OROSHI_ROOT/private/config/secret}"
