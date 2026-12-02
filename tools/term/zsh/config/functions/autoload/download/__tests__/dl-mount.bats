bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
  bats_disable_worktree_aware
  mkdir -p "$BATS_TMP_DIR/mount/sub" "$BATS_TMP_DIR/nas/dest" "$BATS_TMP_DIR/nashome"
  libFolder="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib"
  livePids=()

  # The NAS answers for the share and the home, and is seeded in the caches
  mkdir -p "$BATS_TMP_DIR/state/dl/shares" "$BATS_TMP_DIR/state/dl/hosts"
  echo "/volume2/media" >"$BATS_TMP_DIR/state/dl/shares/hylea-media"
  echo "/var/services/homes/tim" >"$BATS_TMP_DIR/state/dl/hosts/hylea-home"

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

  # wget answers the probe, and writes 5 bytes in the current folder otherwise
  wget() {
    echo "wget $*" >>"$BATS_TMP_DIR/wget.log"
    local url="" arg
    for arg in "$@"; do url="$arg"; done
    if [[ " $* " == *" --spider "* ]]; then
      echo "  Content-Length: 5" >&2
      return 0
    fi
    printf 'hello' >"${url##*/}"
  }
  bats_mock findmnt wget
}

teardown() {
  local pid
  for pid in "${livePids[@]}"; do
    kill -- "-$pid" 2>/dev/null || kill "$pid" 2>/dev/null || true
  done
}

# Fake ssh that starts the launch: logs the call, and prints the pid 4242
mock_ssh_launch() {
  ssh() {
    shift 4
    echo "x" >>"$BATS_TMP_DIR/ssh-calls"
    printf '%s\n' "$*" >>"$BATS_TMP_DIR/ssh.log"
    echo 4242
  }
  bats_mock ssh
}

# Fake ssh that plays the NAS on this machine: the remote command runs in a local sh
# A file named ssh-down makes the host unreachable
mock_ssh_local() {
  ssh() {
    shift 5
    echo "x" >>"$BATS_TMP_DIR/ssh-calls"
    [[ -f "$BATS_TMP_DIR/ssh-down" ]] && return 255
    sh -c "$*"
  }
  bats_mock ssh
}

meta_file() {
  local metas=("$BATS_TMP_DIR"/state/dl/2*/meta.json)
  echo "${metas[0]}"
}

ssh_call_count() {
  [[ -f "$BATS_TMP_DIR/ssh-calls" ]] && wc --lines <"$BATS_TMP_DIR/ssh-calls" || echo 0
}

# Create a Download of the NAS whose process line contains the URL of file.bin
# $1 id, $2 pid, $3 start time
create_remote_download() {
  bats_run_zsh "source '$libFolder/meta.zsh' && __dlMetaCreate \
    --id '$1' \
    --title '$1.bin' \
    --source 'https://example.com/$1.bin?token=secret' \
    --engine wget \
    --host hylea \
    --destination '$BATS_TMP_DIR/nas/dest' \
    --total '100' \
    --pid '$2'"
  local meta="$BATS_TMP_DIR/state/dl/$1/meta.json"
  jq --arg start "$3" '.startedAt = $start' "$meta" >"$meta.tmp"
  mv "$meta.tmp" "$meta"
}

# Start a process group (setsid) whose command line contains the URL of a remote Download
start_remote_process() {
  setsid sh -c 'sleep 33 # https://example.com/'"$1"'.bin?token=secret' &
  livePid=$!
  livePids+=("$livePid")
}

remote_state_folder() {
  echo "$BATS_TMP_DIR/nashome/local/tmp/oroshi/dl"
}

@test "dl from a mount sends the exact launch command through ssh" {
  mock_ssh_launch
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://example.com/file.bin"
  [[ "$status" -eq 0 ]]
  local id="$output"

  bats_run_zsh "source '$libFolder/launcher.zsh' && __dlLaunchCommand \
    '/var/services/homes/tim/local/tmp/oroshi/dl/$id' \
    '/volume2/media/sub' \
    \"wget --continue --output-document 'file.bin' 'https://example.com/file.bin'\""
  local expected="hylea $output"
  [[ "$(cat "$BATS_TMP_DIR/ssh.log")" == "$expected" ]]
}

@test "dl from a mount returns at once with the id, and the NAS downloads" {
  mock_ssh_launch
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://example.com/file.bin"
  [[ "$status" -eq 0 ]]
  [[ "$output" =~ ^[0-9]{8}-[0-9]{4}-[0-9a-f]{3}$ ]]

  # The laptop does not transfer, it only probes
  [[ "$(cat "$BATS_TMP_DIR/wget.log")" == "wget --spider"* ]]
  [[ ! -e "$BATS_TMP_DIR/mount/sub/file.bin" ]]
}

@test "dl from a mount stores the NAS host, the NAS folder and the pid in meta.json" {
  mock_ssh_launch
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://example.com/file.bin"

  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.host' "$meta")" == "hylea" ]]
  [[ "$(jq --raw-output '.destination' "$meta")" == "/volume2/media/sub" ]]
  [[ "$(jq --raw-output '.pid' "$meta")" == "4242" ]]
  [[ "$(jq --raw-output '.state' "$meta")" == "running" ]]
}

@test "dl from a mount keeps the metadata on the laptop" {
  mock_ssh_launch
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://example.com/file.bin"

  [[ "$(cat "$BATS_TMP_DIR/ssh.log")" != *"meta.json"* ]]
  [[ -f "$(meta_file)" ]]
}

@test "dl --attach from a mount stays in the foreground" {
  mock_ssh_launch
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl --attach https://example.com/file.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(ssh_call_count)" == "0" ]]
  [[ "$(cat "$BATS_TMP_DIR/mount/sub/file.bin")" == "hello" ]]

  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.host' "$meta")" == "local" ]]
  [[ "$(jq --raw-output '.state' "$meta")" == "done" ]]
}

@test "dl --list --attach from a mount stays in the foreground" {
  mock_ssh_launch
  printf 'https://example.com/a.bin\nhttps://example.com/b.bin\n' >"$BATS_TMP_DIR/urls.txt"
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl --attach --list '$BATS_TMP_DIR/urls.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(ssh_call_count)" == "0" ]]
  [[ -f "$BATS_TMP_DIR/mount/sub/a.bin" && -f "$BATS_TMP_DIR/mount/sub/b.bin" ]]
}

@test "dl --list from a mount starts every Download on the NAS in one ssh launch" {
  mock_ssh_launch
  printf 'https://example.com/a.bin\nhttps://example.com/b.bin\n' >"$BATS_TMP_DIR/urls.txt"
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl --list '$BATS_TMP_DIR/urls.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(echo "$output" | wc --lines)" == "2" ]]
  [[ "$(ssh_call_count)" == "1" ]]
  [[ "$(cat "$BATS_TMP_DIR/ssh.log")" == *"a.bin"*"b.bin"* ]]
}

@test "dl outside a mount does not call ssh" {
  mock_ssh_launch
  mkdir -p "$BATS_TMP_DIR/local"
  bats_run_zsh "cd '$BATS_TMP_DIR/local' && dl https://example.com/file.bin"
  [[ "$status" -eq 0 ]]
  [[ "$(ssh_call_count)" == "0" ]]
}

@test "dl-list-raw reads all running remote Downloads of a host in one ssh call" {
  mock_ssh_local
  start_remote_process aaa
  create_remote_download aaa "$livePid" 2026-01-01T09:30:00+00:00
  start_remote_process bbb
  create_remote_download bbb "$livePid" 2026-01-01T09:31:00+00:00
  printf '%040d' 0 >"$BATS_TMP_DIR/nas/dest/aaa.bin"
  printf '%010d' 0 >"$BATS_TMP_DIR/nas/dest/bbb.bin"

  bats_run_zsh "dl-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$(ssh_call_count)" == "1" ]]
  [[ "$output" == *"bbb.bin▮wget▮hylea▮$BATS_TMP_DIR/nas/dest▮running▮10▮100▮10▮"* ]]
  [[ "$output" == *"aaa.bin▮wget▮hylea▮$BATS_TMP_DIR/nas/dest▮running▮40▮100▮40▮"* ]]
}

@test "dl-list-raw freezes a remote Download that ended, and does not call ssh for it again" {
  mock_ssh_local
  create_remote_download aaa 999999 2026-01-01T09:30:00+00:00
  printf '%0100d' 0 >"$BATS_TMP_DIR/nas/dest/aaa.bin"
  mkdir -p "$(remote_state_folder)/aaa"
  echo 0 >"$(remote_state_folder)/aaa/exit-code.txt"

  bats_run_zsh "dl-list-raw"
  [[ "$output" == *"▮done▮100▮100▮100▮"* ]]
  [[ "$(ssh_call_count)" == "1" ]]

  bats_run_zsh "dl-list-raw"
  [[ "$output" == *"▮done▮100▮100▮100▮"* ]]
  [[ "$(ssh_call_count)" == "1" ]]
}

@test "dl-list-raw shows unreachable with the last known bytes when the host does not answer" {
  mock_ssh_local
  create_remote_download aaa 4242 2026-01-01T09:30:00+00:00
  bats_run_zsh "source '$libFolder/meta.zsh' && __dlMetaSetProgress aaa 40"
  touch "$BATS_TMP_DIR/ssh-down"

  bats_run_zsh "dl-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"▮unreachable▮40▮100▮40▮"* ]]
}

@test "dl-list-raw reads a Download again once its host answers" {
  mock_ssh_local
  start_remote_process aaa
  create_remote_download aaa "$livePid" 2026-01-01T09:30:00+00:00
  printf '%050d' 0 >"$BATS_TMP_DIR/nas/dest/aaa.bin"
  touch "$BATS_TMP_DIR/ssh-down"
  bats_run_zsh "dl-list-raw"
  [[ "$output" == *"▮unreachable▮"* ]]

  rm "$BATS_TMP_DIR/ssh-down"
  bats_run_zsh "dl-list-raw"
  [[ "$output" == *"▮running▮50▮100▮50▮"* ]]
}

@test "dl-cancel on a remote Download kills the remote process group" {
  mock_ssh_local
  start_remote_process aaa
  create_remote_download aaa "$livePid" 2026-01-01T09:30:00+00:00

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cancelled Download aaa"* ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "cancelled" ]]

  local attempt state
  for attempt in {1..50}; do
    state="$(ps -o stat= -p "$livePid" 2>/dev/null || true)"
    [[ -z "$state" || "$state" == Z* ]] && break
    sleep 0.1
  done
  [[ -z "$state" || "$state" == Z* ]]
}

@test "dl-cancel on a remote Download does not kill a pid that runs another command" {
  mock_ssh_local
  setsid sh -c 'sleep 34; : unrelated' &
  livePid=$!
  livePids+=("$livePid")
  create_remote_download aaa "$livePid" 2026-01-01T09:30:00+00:00

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"not killed"* ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "running" ]]
  [[ -n "$(ps -o stat= -p "$livePid")" ]]
}

@test "dl-cancel says when the host does not answer" {
  mock_ssh_local
  create_remote_download aaa 4242 2026-01-01T09:30:00+00:00
  touch "$BATS_TMP_DIR/ssh-down"

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"unreachable"* ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "running" ]]
}

# Installs a fake anyflip-downloader in the PATH, because the detached process runs in plain sh.
# It records its folder, then writes 4 bytes named after the URL.
setup_site_engine() {
  mkdir -p "$BATS_TMP_DIR/bin"
  cat >"$BATS_TMP_DIR/bin/anyflip-downloader" <<'SCRIPT'
#!/bin/sh
pwd >>"$BATS_TMP_DIR/site-folder"
printf 'book' >"${1##*/}.pdf"
SCRIPT
  chmod +x "$BATS_TMP_DIR/bin/anyflip-downloader"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
  bats_mock_env PATH "$BATS_TMP_DIR/bin:$PATH"
}

@test "dl --list from a mount sends only the direct URLs through ssh" {
  mock_ssh_launch
  setup_site_engine
  printf 'https://example.com/a.bin\nhttps://anyflip.com/abc/book\nhttps://example.com/b.bin\n' >"$BATS_TMP_DIR/urls.txt"

  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl --list '$BATS_TMP_DIR/urls.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(echo "$output" | wc --lines)" == "3" ]]
  [[ "$(ssh_call_count)" == "1" ]]
  [[ "$(cat "$BATS_TMP_DIR/ssh.log")" == *"a.bin"*"b.bin"* ]]
  [[ "$(cat "$BATS_TMP_DIR/ssh.log")" != *"anyflip"* ]]
}

@test "dl from a mount downloads a site URL in a local folder, outside the mount" {
  mock_ssh_launch
  setup_site_engine

  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://anyflip.com/abc/book"
  [[ "$status" -eq 0 ]]
  local id="$output"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/$id/exit-code.txt"

  [[ "$(ssh_call_count)" == "0" ]]
  [[ "$(cat "$BATS_TMP_DIR/site-folder")" == "$BATS_TMP_DIR/state/dl/$id/"* ]]
}

@test "dl from a mount moves the result of a site URL into the mounted folder" {
  mock_ssh_launch
  setup_site_engine

  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://anyflip.com/abc/book"
  local id="$output"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/$id/exit-code.txt"

  [[ "$(cat "$BATS_TMP_DIR/state/dl/$id/exit-code.txt")" == "0" ]]
  [[ "$(cat "$BATS_TMP_DIR/mount/sub/book.pdf")" == "book" ]]
  [[ -z "$(ls -A "$(cat "$BATS_TMP_DIR/site-folder")")" ]]
}

@test "dl from a mount stores the laptop, the work folder and the mounted destination in meta.json" {
  mock_ssh_launch
  setup_site_engine

  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://anyflip.com/abc/book"
  local meta="$(meta_file)"
  [[ "$(jq --raw-output '.host' "$meta")" == "local" ]]
  [[ "$(jq --raw-output '.destination' "$meta")" == "$BATS_TMP_DIR/mount/sub" ]]
  [[ "$(jq --raw-output '.workFolder' "$meta")" == "$BATS_TMP_DIR/state/dl/$output/"* ]]
}

@test "dl from a mount marks a Download failed when the move fails, and says where the file is" {
  mock_ssh_launch
  setup_site_engine
  chmod 500 "$BATS_TMP_DIR/mount/sub"

  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://anyflip.com/abc/book"
  local id="$output"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/$id/exit-code.txt"
  chmod 700 "$BATS_TMP_DIR/mount/sub"

  [[ "$(cat "$BATS_TMP_DIR/state/dl/$id/exit-code.txt")" != "0" ]]
  [[ ! -e "$BATS_TMP_DIR/mount/sub/book.pdf" ]]
  local workFolder="$(jq --raw-output '.workFolder' "$BATS_TMP_DIR/state/dl/$id/meta.json")"
  [[ "$(cat "$workFolder/book.pdf")" == "book" ]]
  grep --quiet --fixed-strings "$workFolder" "$BATS_TMP_DIR/state/dl/$id/output.log"

  bats_run_zsh "dl-list-raw"
  [[ "$output" == *"▮failed▮"* ]]
}

@test "dl-list-raw shows the requested destination of a moved Download" {
  mock_ssh_launch
  setup_site_engine

  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl https://anyflip.com/abc/book"
  bats_wait_for_file "$BATS_TMP_DIR/state/dl/$output/exit-code.txt"

  bats_run_zsh "dl-list-raw"
  [[ "$output" == *"▮anyflip▮local▮$BATS_TMP_DIR/mount/sub▮done▮"* ]]
}

# Make the NAS home a folder of this machine, so the remote scripts write there
seed_nas_home() {
  echo "$BATS_TMP_DIR/nashome" >"$BATS_TMP_DIR/state/dl/hosts/hylea-home"
}

# Turn a remote Download into a queued item of a Batch, whose pid is the pid of the Batch
queue_remote_item() {
  local meta="$BATS_TMP_DIR/state/dl/$1/meta.json"
  jq '.state = "queued" | .batchSize = 3 | .batchIndex = 1' "$meta" >"$meta.tmp"
  mv "$meta.tmp" "$meta"
}

@test "dl --list from a mount creates one queued Download per URL on the NAS" {
  mock_ssh_launch
  printf 'https://example.com/a.bin\nhttps://example.com/b.bin\n' >"$BATS_TMP_DIR/urls.txt"
  bats_run_zsh "cd '$BATS_TMP_DIR/mount/sub' && dl --list '$BATS_TMP_DIR/urls.txt'"
  [[ "$status" -eq 0 ]]
  [[ "$(ssh_call_count)" == "1" ]]

  local id
  for id in $output; do
    [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/$id/meta.json")" == "queued" ]]
    [[ "$(jq --raw-output '.host' "$BATS_TMP_DIR/state/dl/$id/meta.json")" == "hylea" ]]
    [[ "$(jq --raw-output '.pid' "$BATS_TMP_DIR/state/dl/$id/meta.json")" == "4242" ]]
  done
}

@test "dl-list-raw tells a started remote item from a queued one in one ssh call" {
  mock_ssh_local
  seed_nas_home
  start_remote_process aaa
  local itemPid="$livePid"
  start_remote_process bbb
  local batchPid="$livePid"
  create_remote_download aaa "$batchPid" 2026-01-01T09:30:00+00:00
  create_remote_download bbb "$batchPid" 2026-01-01T09:31:00+00:00
  queue_remote_item aaa
  queue_remote_item bbb
  mkdir -p "$(remote_state_folder)/aaa"
  echo "$itemPid" >"$(remote_state_folder)/aaa/pid"

  bats_run_zsh "dl-list-raw"
  [[ "$status" -eq 0 ]]
  [[ "$(ssh_call_count)" == "1" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "running" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/bbb/meta.json")" == "queued" ]]
}

@test "dl-list-raw freezes a queued remote item as failed when its Batch died" {
  mock_ssh_local
  seed_nas_home
  create_remote_download aaa 999999 2026-01-01T09:30:00+00:00
  queue_remote_item aaa

  bats_run_zsh "dl-list-raw"
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "failed" ]]
}

@test "dl-cancel on a queued remote item writes the marker on the NAS in one ssh call" {
  mock_ssh_local
  seed_nas_home
  start_remote_process aaa
  create_remote_download aaa "$livePid" 2026-01-01T09:30:00+00:00
  queue_remote_item aaa

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cancelled Download aaa"* ]]
  [[ "$(ssh_call_count)" == "1" ]]
  [[ -f "$(remote_state_folder)/aaa/cancelled" ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "cancelled" ]]
  [[ -n "$(ps -o stat= -p "$livePid")" ]]
}

@test "dl-cancel on a queued remote item says when the host does not answer" {
  mock_ssh_local
  seed_nas_home
  create_remote_download aaa 4242 2026-01-01T09:30:00+00:00
  queue_remote_item aaa
  touch "$BATS_TMP_DIR/ssh-down"

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Host hylea is unreachable, Download aaa not killed"* ]]
  [[ "$(jq --raw-output '.state' "$BATS_TMP_DIR/state/dl/aaa/meta.json")" == "queued" ]]
}

# Launch an item on the NAS like a Batch does, and wait for its pid file
# $1 id, $2 URL
# The item holds the URL quoted, as an engine command does
launch_remote_item() {
  local folder="$(remote_state_folder)/$1"
  export TEST_URL="$2"
  bats_run_zsh "source '$libFolder/launcher.zsh' && __dlLaunchOn hylea '$folder' '$BATS_TMP_DIR/nas/dest' \"sleep 36 # \${(qq)TEST_URL}\""
  batchPid="$output"
  livePids+=("$batchPid")
  bats_wait_for_file "$folder/pid"
  itemPid="$(<"$folder/pid")"
}

@test "dl-cancel on a remote item of a Batch kills only the item, after the URL check" {
  mock_ssh_local
  seed_nas_home
  local url="https://example.com/it's.bin"
  launch_remote_item aaa "$url"
  create_remote_download aaa "$batchPid" 2026-01-01T09:30:00+00:00
  local meta="$BATS_TMP_DIR/state/dl/aaa/meta.json"
  jq --arg url "$url" '.state = "running" | .batchSize = 3 | .source = $url' "$meta" >"$meta.tmp"
  mv "$meta.tmp" "$meta"

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.state' "$meta")" == "cancelled" ]]

  local attempt state
  for attempt in {1..50}; do
    state="$(ps -o stat= -p "$itemPid" 2>/dev/null || true)"
    [[ -z "$state" || "$state" == Z* ]] && break
    sleep 0.1
  done
  [[ -z "$state" || "$state" == Z* ]]
  # The Batch ends by itself, once its item is gone
  [[ -f "$(remote_state_folder)/aaa/exit-code.txt" ]]
}

@test "dl-cancel on a queued remote item that just started kills the item" {
  mock_ssh_local
  seed_nas_home
  local url="https://example.com/it's.bin"
  launch_remote_item aaa "$url"
  create_remote_download aaa "$batchPid" 2026-01-01T09:30:00+00:00
  local meta="$BATS_TMP_DIR/state/dl/aaa/meta.json"
  jq --arg url "$url" '.state = "queued" | .batchSize = 3 | .source = $url' "$meta" >"$meta.tmp"
  mv "$meta.tmp" "$meta"
  rm "$BATS_TMP_DIR/ssh-calls"

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --raw-output '.state' "$meta")" == "cancelled" ]]
  [[ "$(ssh_call_count)" == "2" ]]
}

@test "dl-cancel on a remote item whose pid file holds another command does not kill it" {
  mock_ssh_local
  seed_nas_home
  setsid sh -c 'sleep 37; : unrelated' &
  livePid=$!
  livePids+=("$livePid")
  create_remote_download aaa 4242 2026-01-01T09:30:00+00:00
  queue_remote_item aaa
  mkdir -p "$(remote_state_folder)/aaa"
  echo "$livePid" >"$(remote_state_folder)/aaa/pid"

  bats_run_zsh "dl-cancel aaa"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Process $livePid is not the process of Download aaa, not killed"* ]]
  [[ -n "$(ps -o stat= -p "$livePid")" ]]
}

@test "dl-cancel --all stops a remote Batch and its item through ssh" {
  mock_ssh_local
  seed_nas_home
  local url="https://example.com/it's.bin"
  launch_remote_item aaa "$url"
  create_remote_download aaa "$batchPid" 2026-01-01T09:30:00+00:00
  local meta="$BATS_TMP_DIR/state/dl/aaa/meta.json"
  jq --arg url "$url" '.state = "running" | .batchSize = 3 | .source = $url' "$meta" >"$meta.tmp"
  mv "$meta.tmp" "$meta"
  rm --force "$BATS_TMP_DIR/ssh-calls"

  bats_run_zsh "dl-cancel --all"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cancelled Download aaa"* ]]
  [[ "${output##*$'\n'}" == "Cancelled 1 Download" ]]
  # The refresh, the Batch kill, the pid read and the item kill
  [[ "$(ssh_call_count)" == "4" ]]
  [[ "$(jq --raw-output '.state' "$meta")" == "cancelled" ]]

  local attempt batchState itemState
  for attempt in {1..50}; do
    batchState="$(ps -o stat= -p "$batchPid" 2>/dev/null || true)"
    itemState="$(ps -o stat= -p "$itemPid" 2>/dev/null || true)"
    [[ ( -z "$batchState" || "$batchState" == Z* ) && ( -z "$itemState" || "$itemState" == Z* ) ]] && break
    sleep 0.1
  done
  [[ -z "$batchState" || "$batchState" == Z* ]]
  [[ -z "$itemState" || "$itemState" == Z* ]]
}
