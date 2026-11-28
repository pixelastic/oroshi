bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Fake findmnt: answers per requested column, filesystem type from $BATS_TMP_DIR/fstype
  findmnt() {
    [[ "$*" == *FSTYPE* ]] && cat "$BATS_TMP_DIR/fstype"
    [[ "$*" == *SOURCE* ]] && echo "//hylea/media"
    return 0
  }
  bats_mock findmnt
}

@test "prints the source of a remote mount" {
  echo "cifs" > "$BATS_TMP_DIR/fstype"
  bats_run_zsh "path-mount-source $BATS_TMP_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "//hylea/media" ]]
}

@test "fails on a local filesystem" {
  echo "ext4" > "$BATS_TMP_DIR/fstype"
  bats_run_zsh "path-mount-source $BATS_TMP_DIR"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "" ]]
}
