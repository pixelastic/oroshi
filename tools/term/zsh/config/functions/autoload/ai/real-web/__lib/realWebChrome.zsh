# Settings of the real Chrome that runs outside the sandbox
# Sourced by real-web-* scripts and by the Chrome launcher, never called from the shell.
# Usage:
# $ source realWebChrome.zsh   # Defines $REAL_WEB_CHROME_PORT and the other constants
# Agents attach to this port with `dev-browser --connect 39222`. Tests override the port and the attempts.
REAL_WEB_CHROME_PORT="${REAL_WEB_CHROME_PORT:-39222}"
REAL_WEB_CHROME_ATTEMPTS="${REAL_WEB_CHROME_ATTEMPTS:-100}"
# The window class of the launcher, which the workspace map places on the backstage workspace
REAL_WEB_CHROME_CLASS="oroshi-real-web"
# The folder that dev-browser uses for its default Chrome profile
REAL_WEB_CHROME_PROFILE_DIRECTORY="$HOME/.dev-browser/v1/chrome-profiles/chrome"
