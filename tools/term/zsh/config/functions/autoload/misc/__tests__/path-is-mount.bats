bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Fake findmnt that prints the filesystem type stored in $BATS_TMP_DIR/fstype
  findmnt() { cat "$BATS_TMP_DIR/fstype"; }
  bats_mock findmnt
}

@test "succeeds on a cifs mount" {
  echo "cifs" > "$BATS_TMP_DIR/fstype"
  bats_run_zsh "path-is-mount $BATS_TMP_DIR"
  [[ "$status" -eq 0 ]]
}

@test "succeeds on an nfs4 mount" {
  echo "nfs4" > "$BATS_TMP_DIR/fstype"
  bats_run_zsh "path-is-mount $BATS_TMP_DIR"
  [[ "$status" -eq 0 ]]
}

@test "succeeds on an sshfs mount" {
  echo "fuse.sshfs" > "$BATS_TMP_DIR/fstype"
  bats_run_zsh "path-is-mount $BATS_TMP_DIR"
  [[ "$status" -eq 0 ]]
}

@test "fails on a local filesystem" {
  echo "ext4" > "$BATS_TMP_DIR/fstype"
  bats_run_zsh "path-is-mount $BATS_TMP_DIR"
  [[ "$status" -eq 1 ]]
}

@test "fails when no path is given" {
  bats_run_zsh "path-is-mount"
  [[ "$status" -eq 1 ]]
}
