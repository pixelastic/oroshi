# Start and stop the Xvfb virtual screen of real-web
# Sourced by real-web scripts, never called from the shell.
# Usage:
# $ source realWebScreen.zsh
# $ realWebStartScreen   # Starts Xvfb on the fixed display, writes it to $REPLY (127.0.0.1:101 by default)
# $ realWebStopScreen    # Stops the Xvfb that realWebStartScreen recorded
# $ realWebEnsureScreen  # Writes the display of the running screen to $REPLY, or starts one
# The process ID of Xvfb lives in $OROSHI_FOLDER_STATE/real-web/xvfb.pid.
# Clients of the screen need the cookie in $REAL_WEB_AUTH_FILE, as XAUTHORITY.
REAL_WEB_SCREEN_SIZE="1280x900x24"
REAL_WEB_SCREEN_ATTEMPTS=50
# A fixed display, away from :0 which the Wayland session serves with Xwayland. Tests override it.
# The sandbox grants the TCP port of each display (6000 + its number) in the dev-browser concern.
REAL_WEB_DISPLAY="${REAL_WEB_DISPLAY:-:101}"
REAL_WEB_AUTH_FILE="$OROSHI_FOLDER_STATE/real-web/xauth"

function realWebStartScreen() {
  setopt local_options err_return no_monitor

  local directory="$OROSHI_FOLDER_STATE/real-web"
  local displayFile="$directory/display.txt"
  local logFile="$directory/xvfb.log"
  mkdir --parents "$directory"
  : >|"$displayFile"

  # A screen from a previous start would leak, so stop it first
  realWebStopScreen

  # An empty file drops the cookie of a previous start, where a missing file would make xauth warn
  # Only the user may read the cookie
  (umask 077 && : >|"$REAL_WEB_AUTH_FILE")

  # xauth has no long flags
  # zsh-lint disable=noShortFlags
  xauth \
    -q \
    -f "$REAL_WEB_AUTH_FILE" \
    add "$REAL_WEB_DISPLAY" MIT-MAGIC-COOKIE-1 "$(mcookie)"

  # A sandbox refuses the abstract X11 socket, and X clients then give up without trying the socket file.
  # So Xvfb listens on TCP only, and refuses any client without the cookie of this start.
  # Xvfb must not pick the display itself: with -nolisten local it takes :0,
  # which a Wayland session already serves with Xwayland, so Chrome would open on the real screen.
  # Xvfb writes the display number on file descriptor 3 once it is ready.
  Xvfb \
    "$REAL_WEB_DISPLAY" \
    -displayfd 3 \
    -auth "$REAL_WEB_AUTH_FILE" \
    -screen 0 "$REAL_WEB_SCREEN_SIZE" \
    -listen tcp \
    -nolisten unix \
    -nolisten local \
    3>"$displayFile" >"$logFile" 2>&1 &!
  print -r -- "$!" >|"$directory/xvfb.pid"

  # Wait for Xvfb to report its display
  local attempt
  for attempt in {1..$REAL_WEB_SCREEN_ATTEMPTS}; do
    [[ -s "$displayFile" ]] && break
    sleep 0.1
  done

  if [[ ! -s "$displayFile" ]]; then
    echoerr "real-web: Xvfb did not start on $REAL_WEB_DISPLAY"
    [[ -s "$logFile" ]] && echoerr "$(<"$logFile")"
    realWebStopScreen
    return 1
  fi

  REPLY="127.0.0.1:$(<"$displayFile")"
}

function realWebStopScreen() {
  setopt local_options err_return

  local pidFile="$OROSHI_FOLDER_STATE/real-web/xvfb.pid"
  # Nothing to stop when no screen was recorded
  [[ ! -f "$pidFile" ]] && return 0

  local pid="$(<"$pidFile")"
  rm --force "$pidFile"

  # The recorded ID may belong to another process by now, so only stop an Xvfb
  realWebIsXvfb "$pid" || return 0

  process-kill "$pid"
}

# Succeed when the given process ID belongs to an Xvfb
function realWebIsXvfb() {
  [[ "$(process-name "$1" 2>/dev/null)" == "Xvfb" ]]
}

# Write the display of the virtual screen to $REPLY, and start the screen when none runs
function realWebEnsureScreen() {
  setopt local_options err_return

  local directory="$OROSHI_FOLDER_STATE/real-web"
  local pidFile="$directory/xvfb.pid"
  local displayFile="$directory/display.txt"

  # Without a recorded screen, start one
  if [[ ! -f "$pidFile" || ! -s "$displayFile" ]]; then
    realWebStartScreen
    return
  fi

  # A recorded Xvfb that no longer runs is replaced
  if ! realWebIsXvfb "$(<"$pidFile")"; then
    realWebStartScreen
    return
  fi

  REPLY="127.0.0.1:$(<"$displayFile")"
}
