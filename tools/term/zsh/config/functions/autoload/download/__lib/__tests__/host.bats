bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  mkdir -p "$BATS_TMP_DIR/mount/sub" "$BATS_TMP_DIR/local"
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/host.zsh'"
  echo "/volume2/media" >"$BATS_TMP_DIR/ls-output"

  # Fake findmnt: the folder "mount" is a cifs mount of //hylea/media, the rest is local
  findmnt() {
    if [[ "$2" != "$BATS_TMP_DIR/mount"* ]]; then
      [[ "$*" == *FSTYPE* ]] && echo "ext4"
      return 0
    fi
    [[ "$*" == *FSTYPE* ]] && echo "cifs"
    [[ "$*" == *SOURCE* ]] && echo "//hylea/media"
    [[ "$*" == *TARGET* ]] && echo "$BATS_TMP_DIR/mount"
    return 0
  }

  # Fake ssh: logs each call, and answers the home and the share folder
  ssh() {
    echo "$*" >>"$BATS_TMP_DIR/ssh-raw.log"
    shift 4
    echo "$*" >>"$BATS_TMP_DIR/ssh.log"
    [[ "$*" == *'echo $HOME'* ]] && echo "/var/services/homes/tim"
    [[ "$*" == *'ls -d'* ]] && cat "$BATS_TMP_DIR/ls-output"
    return 0
  }
  bats_mock findmnt ssh
}

@test "a local path is not remote" {
  bats_run_zsh "$sourcePrefix && dl-host-is-remote '$BATS_TMP_DIR/local'"
  [[ "$status" -ne 0 ]]
}

@test "a path under a mount is remote" {
  bats_run_zsh "$sourcePrefix && dl-host-is-remote '$BATS_TMP_DIR/mount/sub'"
  [[ "$status" -eq 0 ]]
}

@test "resolve fails on a local path" {
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/local'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}

@test "resolves a path under the mount to the remote folder of the share" {
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount/sub'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "hylea▮/volume2/media/sub" ]]
}

@test "resolves the mount root to the folder of the share" {
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount'"
  [[ "$output" == "hylea▮/volume2/media" ]]
}

@test "looks for the share under the volumes of the host" {
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount/sub'"
  [[ "$(cat "$BATS_TMP_DIR/ssh.log")" == 'hylea ls -d /volume*/media' ]]
}

@test "caches the share folder, and does not call ssh again for it" {
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount/sub' && dl-host-resolve '$BATS_TMP_DIR/mount/sub'"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/state/dl/shares/hylea-media")" == "/volume2/media" ]]
  [[ "$(grep --count 'ls -d' "$BATS_TMP_DIR/ssh.log")" == "1" ]]
}

@test "fails with a message when the share folder is ambiguous" {
  printf '/volume1/media\n/volume2/media\n' >"$BATS_TMP_DIR/ls-output"
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount/sub'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Ambiguous"* ]]
  [[ ! -e "$BATS_TMP_DIR/state/dl/shares/hylea-media" ]]
}

@test "fails with a message when the share folder is not found" {
  : >"$BATS_TMP_DIR/ls-output"
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount/sub'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not found"* ]]
}

@test "prints the state folder of the host under its home, and reads the home once" {
  bats_run_zsh "$sourcePrefix && dl-host-state-folder hylea && dl-host-state-folder hylea"
  [[ "$output" == "/var/services/homes/tim/local/tmp/oroshi/dl
/var/services/homes/tim/local/tmp/oroshi/dl" ]]
  [[ "$(grep --count 'echo' "$BATS_TMP_DIR/ssh.log")" == "1" ]]
}

@test "gives up fast on a host that does not answer, and never asks for a password" {
  bats_run_zsh "$sourcePrefix && dl-host-resolve '$BATS_TMP_DIR/mount/sub'"
  [[ "$(head --lines 1 "$BATS_TMP_DIR/ssh-raw.log")" == "-o BatchMode=yes -o ConnectTimeout=5 hylea ls -d /volume*/media" ]]
}
