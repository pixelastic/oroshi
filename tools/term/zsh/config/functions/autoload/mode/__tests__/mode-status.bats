bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR"
  mkdir -p "$BATS_TMP_DIR/modes"
}

@test "shows all three modes" {
  bats_run_zsh "mode-status"
  [[ "$status" -eq 0 ]]
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"sound"* ]]
  [[ "$stripped" == *"mic2txt-autosubmit"* ]]
  [[ "$stripped" == *"mic2txt-model"* ]]
}

@test "shows defaults when no mode files exist" {
  bats_run_zsh "mode-status"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"sound"*"disabled"* ]]
  [[ "$stripped" == *"mic2txt-autosubmit"*"enabled"* ]]
  [[ "$stripped" == *"mic2txt-model"*"deepgram"* ]]
  [[ "$stripped" == *"mic2txt-postprocess"*"none"* ]]
}

@test "reflects enabled boolean mode" {
  echo "enabled" > "$BATS_TMP_DIR/modes/sound"

  bats_run_zsh "mode-status"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"sound"*"enabled"* ]]
}

@test "reflects custom enum value" {
  echo "groq" > "$BATS_TMP_DIR/modes/mic2txt-model"

  bats_run_zsh "mode-status"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"mic2txt-model"*"groq"* ]]
}

@test "dashboard output does not contain slack" {
  bats_run_zsh "mode-status"
  [[ "$status" -eq 0 ]]
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" != *"slack"* ]]
}

@test "dashboard output does not contain language" {
  bats_run_zsh "mode-status"
  [[ "$status" -eq 0 ]]
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" != *"language"* ]]
}

@test "displays modes in top bar order" {
  bats_run_zsh "mode-status"
  local stripped="$(bats_strip_ansi "$output")"

  # Extract line numbers for each mode to verify order
  local line1="$(echo "$stripped" | grep -n "sound" | head -1 | cut -d: -f1)"
  local line2="$(echo "$stripped" | grep -n "mic2txt-autosubmit" | head -1 | cut -d: -f1)"
  local line3="$(echo "$stripped" | grep -n "mic2txt-model" | head -1 | cut -d: -f1)"
  local line4="$(echo "$stripped" | grep -n "mic2txt-postprocess" | head -1 | cut -d: -f1)"

  [[ $line1 -lt $line2 ]]
  [[ $line2 -lt $line3 ]]
  [[ $line3 -lt $line4 ]]
}

@test "displays clipboard as the autosubmit value" {
  echo "clipboard" > "$BATS_TMP_DIR/modes/mic2txt-autosubmit"

  bats_run_zsh "mode-status"
  [[ "$status" -eq 0 ]]
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"mic2txt-autosubmit"*"clipboard"* ]]
}

@test "colors clipboard differently from disabled" {
  echo "clipboard" > "$BATS_TMP_DIR/modes/mic2txt-autosubmit"
  bats_run_zsh "mode-status | grep mic2txt-autosubmit"
  local clipboardLine="$output"

  echo "disabled" > "$BATS_TMP_DIR/modes/mic2txt-autosubmit"
  bats_run_zsh "mode-status | grep mic2txt-autosubmit"
  local disabledLine="$output"

  local clipboardColor="${clipboardLine%%clipboard*}"
  local disabledColor="${disabledLine%%disabled*}"
  [[ "$clipboardColor" != "$disabledColor" ]]
}

@test "reflects custom postprocess value" {
  echo "midjourney" > "$BATS_TMP_DIR/modes/mic2txt-postprocess"

  bats_run_zsh "mode-status"
  local stripped="$(bats_strip_ansi "$output")"
  [[ "$stripped" == *"mic2txt-postprocess"*"midjourney"* ]]
}
