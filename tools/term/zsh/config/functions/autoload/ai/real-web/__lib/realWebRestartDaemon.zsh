# Restart the dev-browser daemon on the given display
# Sourced by real-web scripts, never called from the shell.
# Usage:
# $ source realWebRestartDaemon.zsh
# $ realWebRestartDaemon :99   # Stops the daemon, then starts it headed on :99
# The daemon keeps the DISPLAY it started with, so a daemon that runs on another display must stop first.
function realWebRestartDaemon() {
  setopt local_options err_return

  local display="$1"

  # Require a display, otherwise the daemon would inherit the wrong one
  if [[ "$display" == "" ]]; then
    echoerr "realWebRestartDaemon: display is required"
    return 1
  fi

  # Stopping a daemon that does not run is not an error
  dev-browser stop || true

  # Running a script starts the daemon, which launches a headed Chrome on its DISPLAY
  DISPLAY="$display" dev-browser <<<'await browser.listPages()'
}
