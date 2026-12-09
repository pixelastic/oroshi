bats_load_library 'helper'

setup() {
  bats_tmp_dir

  LIB="$(dirname "$BATS_TEST_DIRNAME")/removeGroupWriteFromExecutables.zsh"
  BIN="$BATS_TMP_DIR/bin"
  mkdir -p "$BIN"
  chmod 775 "$BIN"
}

@test "removes the group and other write bits from the files and the folder" {
  echo '#!/bin/sh' >"$BIN/tool"
  chmod 777 "$BIN/tool"
  bats_run_zsh "source '$LIB' && removeGroupWriteFromExecutables '$BIN'"
  [[ "$status" -eq 0 ]]
  [[ "$(stat --format=%a "$BIN/tool")" == "755" ]]
  [[ "$(stat --format=%a "$BIN")" == "755" ]]
}

@test "keeps the owner bits" {
  echo '#!/bin/sh' >"$BIN/tool"
  chmod 770 "$BIN/tool"
  bats_run_zsh "source '$LIB' && removeGroupWriteFromExecutables '$BIN'"
  [[ "$(stat --format=%a "$BIN/tool")" == "750" ]]
}

@test "removes the write bits from a symlink target and from its folder" {
  local targetFolder="$BATS_TMP_DIR/pipx/venv/bin"
  mkdir -p "$targetFolder"
  chmod 775 "$targetFolder"
  echo '#!/bin/sh' >"$targetFolder/tool"
  chmod 775 "$targetFolder/tool"
  ln --symbolic "$targetFolder/tool" "$BIN/tool"
  bats_run_zsh "source '$LIB' && removeGroupWriteFromExecutables '$BIN'"
  [[ "$(stat --format=%a "$targetFolder/tool")" == "755" ]]
  [[ "$(stat --format=%a "$targetFolder")" == "755" ]]
}

@test "does not touch the files under node_modules" {
  mkdir -p "$BIN/node_modules/pkg"
  chmod 775 "$BIN/node_modules/pkg"
  bats_run_zsh "source '$LIB' && removeGroupWriteFromExecutables '$BIN'"
  [[ "$(stat --format=%a "$BIN/node_modules/pkg")" == "775" ]]
}

@test "skips a folder that does not exist" {
  bats_run_zsh "source '$LIB' && removeGroupWriteFromExecutables '$BATS_TMP_DIR/missing' '$BIN'"
  [[ "$status" -eq 0 ]]
  [[ "$(stat --format=%a "$BIN")" == "755" ]]
}

@test "handles a folder without any symlink" {
  bats_run_zsh "source '$LIB' && removeGroupWriteFromExecutables '$BIN'"
  [[ "$status" -eq 0 ]]
}
