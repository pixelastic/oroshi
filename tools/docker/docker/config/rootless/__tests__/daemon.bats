bats_load_library 'helper'

# rootlesskit gives a user namespace where the current user is root, so the script
# runs without sudo. Changes to /etc, /run and /media stay inside this namespace.
setup_file() {
  rootlesskit true || skip "rootlesskit cannot create a user namespace here"
}

setup() {
  bats_tmp_dir
  export DAEMON="$BATS_TEST_DIRNAME/../daemon"

  # Replaces dockerd-rootless.sh: the last command of the script, run as docker-rootless
  cat >"$BATS_TMP_DIR/dockerd-rootless.sh" <<'FAKE'
#!/usr/bin/env bash
echo "user: $(id --user --name)"
echo "home: $(ls /home)"
echo "media: $(ls /media)"
echo "dockerd: $DOCKERD"
echo "arguments: $*"
touch /mnt/1/from-daemon
# dockerd also creates its socket without group access, then runs chmod
umask 0177
touch /run/docker-rootless/socket/docker.sock
chmod 660 /run/docker-rootless/socket/docker.sock
FAKE
  chmod +x "$BATS_TMP_DIR/dockerd-rootless.sh"

  # /media/dev and /media/worktrees are shared, /media/private is a personal folder
  cat >"$BATS_TMP_DIR/namespace" <<'NAMESPACE'
#!/usr/bin/env bash
set -e
for file in passwd group; do
  cp --remove-destination "$(realpath "/etc/$file")" "/etc/$file"
done
echo "docker-rootless:x:4242:4242::/var/lib/docker-rootless:/usr/sbin/nologin" >>/etc/passwd
echo "docker-rootless:x:4242:" >>/etc/group
# --copy-up links to the files of an installed daemon. Without these links, the
# test writes its own config and run folder
rm --force /etc/docker-rootless.conf /run/docker-rootless
{
  echo "HOST_USER=$USER"
  echo "SHARED_FOLDERS=(/media/dev /media/worktrees)"
} >/etc/docker-rootless.conf

mount --types tmpfs tmpfs /media
mkdir /media/{dev,worktrees,private}
echo "secret" >/media/private/key
chown --recursive "$USER:" /media/{dev,worktrees,private}
mount --bind "$BATS_TMP_DIR/dockerd-rootless.sh" /usr/bin/dockerd-rootless.sh

# Like the unit, read no zsh startup file of a user
export ZDOTDIR=/usr/local/lib/docker-rootless
source "$BATS_TMP_DIR/scenario"
NAMESPACE
  chmod +x "$BATS_TMP_DIR/namespace"
}

# Run the commands of stdin in the namespace, once the folders are ready
run_in_namespace() {
  cat >"$BATS_TMP_DIR/scenario"
  run rootlesskit --copy-up=/etc --copy-up=/run "$BATS_TMP_DIR/namespace"
  # Bats shows $output when the test fails
  echo "$output"
}

@test "runs the daemon as docker-rootless, with its own dockerd" {
  run_in_namespace <<<'"$DAEMON"'
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"user: docker-rootless"* ]]
  [[ "$output" == *"dockerd: "*"/rootless/dockerd"* ]]
  [[ "$output" == *"--host unix:///run/docker-rootless/socket/docker.sock"* ]]
}

@test "shows only the shared folders to the daemon" {
  run_in_namespace <<<'"$DAEMON"'
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"home: "$'\n'"media: dev"$'\n'"worktrees"$'\n'"dockerd:"* ]]
}

@test "gives the files written by the daemon to the host user" {
  run_in_namespace <<'EOS'
"$DAEMON"
echo "owner: $(stat --format %U:%G /media/dev/from-daemon)"
EOS
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"owner: $USER:$(id --group --name)"* ]]
}

@test "opens the default socket to the host user only" {
  run_in_namespace <<'EOS'
"$DAEMON"
can_use_socket() {
  setpriv --reuid="$1" --regid="$1" --clear-groups \
    bash -c '[[ -r /run/docker.sock && -w /run/docker.sock ]]'
}
can_use_socket "$(id --user "$USER")" && echo "host user: yes"
can_use_socket 12345 || echo "other user: no"
EOS
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"host user: yes"* ]]
  [[ "$output" == *"other user: no"* ]]
}

@test "starts again after a first run" {
  run_in_namespace <<'EOS'
"$DAEMON"
"$DAEMON"
EOS
  [[ "$status" -eq 0 ]]
}

@test "refuses a shared folder replaced by a link to a personal folder" {
  run_in_namespace <<'EOS'
rmdir /media/worktrees
ln --symbolic /media/private /media/worktrees
"$DAEMON"
EOS
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"/media/worktrees leads to /media/private"* ]]
  [[ "$output" != *"user: docker-rootless"* ]]
}

@test "refuses a shared folder whose parent is replaced by a link" {
  run_in_namespace <<'EOS'
mkdir /media/private/projects
chown "$USER:" /media/private/projects
ln --symbolic /media/private /media/parent
echo "SHARED_FOLDERS=(/media/parent/projects)" >>/etc/docker-rootless.conf
"$DAEMON"
EOS
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"/media/parent/projects leads to /media/private/projects"* ]]
  [[ "$output" != *"user: docker-rootless"* ]]
}

@test "refuses a shared folder that is not mapped to the daemon user" {
  run_in_namespace <<'EOS'
chown 12345 /media/worktrees
"$DAEMON"
EOS
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"/media/worktrees is not mapped to docker-rootless"* ]]
  [[ "$output" != *"user: docker-rootless"* ]]
}

@test "refuses a missing shared folder" {
  run_in_namespace <<'EOS'
rmdir /media/worktrees
"$DAEMON"
EOS
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"/media/worktrees does not exist"* ]]
  [[ "$output" != *"user: docker-rootless"* ]]
}
