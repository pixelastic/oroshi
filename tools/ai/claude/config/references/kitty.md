# Kitty helpers

Use these helpers to control Kitty windows, tabs and the terminal.

- `kitty-ctrl-p`: Open ctrl-p file picker in overlay and send selection to
  parent window
- `kitty-debug`: Launch Kitty with debug session to test statusbar with multiple
  tabs
- `kitty-helper-claude-start`: Helper: run Claude in a kitty window, forwarding
  all args to claude
- `kitty-is-running`: Check if a live Kitty instance answers remote control
- `kitty-notify`: Add a Notification Marker (if OS Window unfocused or Current
  Tab inactive) and play a sound
- `kitty-os-window-focus`: Raise the Kitty OS window and give it focus (from
  outside kitty)
- `kitty-os-window-is-focused`: Check if the kitty OS window is the
  Wayland-level focused application
- `kitty-overlay-window-id`: Get the parent window ID of the current overlay
  window
- `kitty-popup-autocorrect`: Prompt for a misheard word and its replacement, and
  add them to the mic2txt autocorrect rules
- `kitty-popup-sidequest`: Prompt for a request and start a detached sidequest
  from it
- `kitty-popup-skala`: Prompt for one command and add it to the Claude Code
  skills allowlist
- `kitty-pwd`: Print the cwd of the focused window in the focused tab
- `kitty-redraw`: Force immediate Tab Bar Redraw via kitty set-tab-color hack
- `kitty-reload`: Reload Kitty tab bar modules and redraw with worktree-aware
  source path
- `kitty-remote`: Wrapper around 'kitty @' that automatically handles the Unix
  socket
- `kitty-restore`: Start kitty and restore the last saved session if available.
- `kitty-session-save`: Save the current kitty session to disk, silently and
  atomically
- `kitty-tab-active-id`: Print the ID of the Active Tab of the OS Window
- `kitty-tab-create`: Create a new Kitty tab with the given title, right after
  the current tab
- `kitty-tab-create-interactive`: Interactively select a project using fzf and
  create a kitty tab
- `kitty-tab-current-id`: Print the ID of the Current Tab, the tab that holds
  $KITTY_WINDOW_ID
- `kitty-tab-exists`: Check if a Kitty tab with the given title exists
- `kitty-tab-id-by-name`: Print the ID of the tab with the given title
- `kitty-tab-is-active`: Check if a tab is the Active Tab
- `kitty-tab-layout`: Get the layout of a specific tab or the current tab
- `kitty-tab-layout-switch`: Switch the layout of a specific tab
- `kitty-tab-notification-add`: Add tab to notification list
- `kitty-tab-notification-remove`: Remove tab from notification list
- `kitty-tab-switch`: Switch focus to a tab by Tab ID
- `kitty-tab-title`: Print the title of the current Kitty tab or of a given tab
- `kitty-tab-window-count`: Get the number of windows in a specific Kitty tab
- `kitty-tabs-list-raw`: View list of all kitty tabs
- `kitty-uuid`: Get the UUID of the running kitty instance
- `kitty-window-active-id`: Print the ID of the Active Window of the Active Tab
- `kitty-window-create`: Create a new Kitty window with a given
  oroshi_windowName
- `kitty-window-current-id`: Print the ID of the Current Window, the window
  running this shell
- `kitty-window-exists`: Check if a Kitty window with the given
  oroshi_windowName exists
- `kitty-window-filter-process`: Find the window ID running a given process in a
  tab
- `kitty-window-focus`: Focus a specific Kitty window by ID
- `kitty-window-get-var`: Get a user variable from a specific window
- `kitty-window-highlight`: Set background color on a Kitty window
- `kitty-window-highlight-reset`: Reset background color on a Kitty window to
  default
- `kitty-window-id-by-name`: Print the ID of the window with the given
  oroshi_windowName
- `kitty-window-is-active`: Check if a window is the Active Window
- `kitty-window-list-raw`: List all windows in a parsable format
- `kitty-window-move`: Move a window to a different tab
- `kitty-window-paste`: Bracket-paste clipboard content into a Kitty window by
  ID
- `kitty-window-process`: Print the foreground process name of a kitty window
- `kitty-window-send-text`: Send text to a Kitty window by ID as keyboard input
- `kitty-window-set-var`: Set user variables on a specific window
- `kitty-window-tab-id`: Get the tab ID of a specific window
- `kitty-window-text`: Print the text currently displayed in a kitty window
- `kitty-window-toggle-claude`: Toggle between current window and a dedicated
  Claude Code window
- `kitty-window-width`: Get the column width of a Kitty window

If unsure about flags, run `<helper> --help`.
