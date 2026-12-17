# Start and stop the Xvfb virtual screen of real-web
# Sourced by real-web scripts, never called from the shell.
# Usage:
# $ source realWebScreen.zsh
# $ realWebStartScreen   # Starts Xvfb on a free display, writes it to $REPLY (such as :99)
# $ realWebStopScreen    # Stops the Xvfb that realWebStartScreen recorded
# The process ID of Xvfb lives in $OROSHI_FOLDER_STATE/real-web/xvfb.pid.
REAL_WEB_SCREEN_SIZE="1280x900x24"
REAL_WEB_SCREEN_ATTEMPTS=50

function realWebStartScreen() {
  setopt local_options err_return no_monitor

  local directory="$OROSHI_FOLDER_STATE/real-web"
  local displayFile="$directory/display.txt"
  mkdir --parents "$directory"
  : >|"$displayFile"

  # A screen from a previous start would leak, so stop it first
  realWebStopScreen

  # Xvfb picks a free display and writes its number on file descriptor 3
  Xvfb \
    -displayfd 3 \
    -screen 0 "$REAL_WEB_SCREEN_SIZE" \
    -nolisten tcp \
    3>"$displayFile" >/dev/null 2>&1 &!
  print -r -- "$!" >|"$directory/xvfb.pid"

  # Wait for Xvfb to report its display
  local attempt
  for attempt in {1..$REAL_WEB_SCREEN_ATTEMPTS}; do
    [[ -s "$displayFile" ]] && break
    sleep 0.1
  done

  if [[ ! -s "$displayFile" ]]; then
    echoerr "real-web: Xvfb did not report its display"
    realWebStopScreen
    return 1
  fi

  REPLY=":$(<"$displayFile")"
}

function realWebStopScreen() {
  setopt local_options err_return

  local pidFile="$OROSHI_FOLDER_STATE/real-web/xvfb.pid"
  # Nothing to stop when no screen was recorded
  [[ ! -f "$pidFile" ]] && return 0

  local pid="$(<"$pidFile")"
  rm --force "$pidFile"

  # The recorded ID may belong to another process by now, so only stop an Xvfb
  [[ "$(process-name "$pid" 2>/dev/null)" != "Xvfb" ]] && return 0

  process-kill "$pid"
}
