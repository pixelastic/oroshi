# Restart the dev-browser daemon on a display, and carry the open page across
# Sourced by real-web scripts, never called from the shell.
# Usage:
# $ source realWebRestartDaemon.zsh
# $ realWebRestartDaemon :99   # Stops the daemon, waits for the profile to be free, then starts it headed on :99
# $ realWebRestartDaemon 127.0.0.1:101 ~/xauth   # Same, with the cookie file the display asks for
# $ realWebSwitchDisplay :0    # Same, and reopens the current page. Prints its URL
# Without a cookie file, the daemon keeps the XAUTHORITY of the caller.
# The daemon keeps the DISPLAY it started with, so a daemon that runs on another display must stop first.
# Chrome only unlocks its profile once it has flushed it, so a start waits for the lock to clear.
REAL_WEB_PAGE_NAME="main"
REAL_WEB_PROFILE_ROOT="${REAL_WEB_PROFILE_ROOT:-$HOME/.dev-browser}"
REAL_WEB_PROFILE_ATTEMPTS="${REAL_WEB_PROFILE_ATTEMPTS:-100}"

function realWebRestartDaemon() {
  setopt local_options err_return

  local display="$1"
  local authFile="$2"

  # Require a display, otherwise the daemon would inherit the wrong one
  if [[ "$display" == "" ]]; then
    echoerr "realWebRestartDaemon: display is required"
    return 1
  fi

  # Stopping a daemon that does not run is not an error
  dev-browser stop || true

  realWebWaitProfileFree

  # Chrome binds its singleton socket in a random folder of its temp folder.
  # A sandbox can only grant a known folder, so Chrome gets one inside the profile root.
  local tempFolder="$REAL_WEB_PROFILE_ROOT/v1/tmp"
  mkdir --parents "$tempFolder"

  [[ "$authFile" != "" ]] && local -x XAUTHORITY="$authFile"

  # Running a script starts the daemon, which launches a headed Chrome on its DISPLAY
  # The sandbox can only grant a known debugging port, so Chrome starts through a script that fixes it
  DISPLAY="$display" TMPDIR="$tempFolder" DEV_BROWSER_CHROME="$OROSHI_ROOT/tools/ai/dev-browser/chrome" \
    dev-browser <<<'await browser.listPages()'
}

# Wait until no Chrome holds the profile, so the next Chrome never meets a lock
function realWebWaitProfileFree() {
  setopt local_options err_return

  local attempt
  for attempt in {1..$REAL_WEB_PROFILE_ATTEMPTS}; do
    local locks="$(find "$REAL_WEB_PROFILE_ROOT" \
      -maxdepth 4 \
      -name SingletonLock 2>/dev/null)"
    [[ "$locks" == "" ]] && return 0
    sleep 0.1
  done

  echoerr "real-web: the Chrome profile is still locked."
  echoerr "Close the Chrome that uses $REAL_WEB_PROFILE_ROOT"
  return 1
}

# Write the URL of the first open page to $REPLY. Fail when no page is open
function realWebCurrentUrl() {
  setopt local_options err_return

  local script='const pages = await browser.listPages();
console.log(pages.map(page => page.url).find(url => url.startsWith("http")) ?? "")'
  REPLY="$(dev-browser <<<"$script")"

  if [[ "$REPLY" == "" ]]; then
    echoerr "real-web: no page is open"
    return 1
  fi
}

# Restart the daemon on the given display and reopen the page that was open
function realWebSwitchDisplay() {
  setopt local_options err_return

  local display="$1"
  local authFile="$2"

  realWebCurrentUrl
  local url="$REPLY"

  realWebRestartDaemon "$display" "$authFile"

  # jq quotes the URL as a JavaScript string
  local literal="$(jq \
    --null-input \
    --compact-output \
    --arg url "$url" \
    '$url')"
  local script="const page = await browser.getPage('$REAL_WEB_PAGE_NAME');
await page.goto($literal)"
  dev-browser <<<"$script"

  echo "$url"
}
