bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Default mocks: OS Window focused, current tab 42, active tab 7
  kitty-tab-current-id() { echo "42"; }
  kitty-os-window-is-focused() { return 0; }
  kitty-tab-is-active() { return 1; }
  kitty-tab-notification-add() { echo "$1" > "$BATS_TMP_DIR/notification-add-arg"; }
  audio-play-oroshi() { echo "$1" > "$BATS_TMP_DIR/sound-played"; }
  bats_mock kitty-tab-current-id kitty-os-window-is-focused kitty-tab-is-active kitty-tab-notification-add audio-play-oroshi
}

# When the current tab is not the active tab

@test "adds a Notification Marker to the current tab when it is not active" {
  bats_run_zsh "kitty-notify"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/notification-add-arg")" == "42" ]]
}

@test "plays the sound when --sound is provided and the tab is not active" {
  bats_run_zsh "kitty-notify --sound claude-stop.mp3"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/sound-played")" == "claude-stop.mp3" ]]
}

@test "plays the default sound when --sound is omitted" {
  bats_run_zsh "kitty-notify"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/sound-played")" == "notification.mp3" ]]
}

@test "does not play sound when --sound no" {
  bats_run_zsh "kitty-notify --sound no"

  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/sound-played" ]]
}

# When the OS Window has no focus

@test "adds a Notification Marker when the OS Window has no focus, even on the active tab" {
  kitty-os-window-is-focused() { return 1; }
  kitty-tab-is-active() { return 0; }
  bats_mock kitty-os-window-is-focused kitty-tab-is-active

  bats_run_zsh "kitty-notify"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/notification-add-arg")" == "42" ]]
}

# When the OS Window is focused and the current tab is active

@test "does not add a Notification Marker when the OS Window is focused and the tab is active" {
  kitty-tab-is-active() { return 0; }
  bats_mock kitty-tab-is-active

  bats_run_zsh "kitty-notify"

  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/notification-add-arg" ]]
}

@test "still plays the sound when the tab is active and --sound is provided" {
  kitty-tab-is-active() { return 0; }
  bats_mock kitty-tab-is-active

  bats_run_zsh "kitty-notify --sound claude-stop.mp3"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/sound-played")" == "claude-stop.mp3" ]]
}

# Error resilience

@test "adds no Notification Marker when kitty-tab-current-id prints nothing" {
  kitty-tab-current-id() { return 0; }
  bats_mock kitty-tab-current-id

  bats_run_zsh "kitty-notify"

  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/notification-add-arg" ]]
}

@test "returns 0 and still plays sound when kitty-tab-current-id fails" {
  kitty-tab-current-id() { return 1; }
  bats_mock kitty-tab-current-id

  bats_run_zsh "kitty-notify --sound claude-stop.mp3"

  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/sound-played")" == "claude-stop.mp3" ]]
}

@test "returns 0 even when audio-play-oroshi fails" {
  audio-play-oroshi() { return 1; }
  bats_mock audio-play-oroshi

  bats_run_zsh "kitty-notify --sound claude-stop.mp3"

  [[ "$status" -eq 0 ]]
}
