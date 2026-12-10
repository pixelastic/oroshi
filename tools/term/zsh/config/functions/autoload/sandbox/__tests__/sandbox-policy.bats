bats_load_library 'helper'

# Queries the real profile through `nono why`, which never runs a command nor
# touches the queried path.
setup() {
  PROFILE="$OROSHI_ROOT/private/config/ai/nono/oroshi.json"
}

# Prints the status (allowed/denied) for a `nono why` query
why() {
  nono why --profile "$PROFILE" --json "$@" | jq --raw-output '.status'
}

# Asserts each "<expected> <path> <op>" line against the profile
assert_paths() {
  local failures=()
  local line expected path op actual
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    read -r expected path op <<<"$line"
    path="${path//\$HOME/$HOME}"
    actual="$(why --path "$path" --op "$op")"
    [[ "$actual" == "$expected" ]] || failures+=("$path $op: expected $expected, got $actual")
  done <<<"$1"

  if ((${#failures[@]} > 0)); then
    printf '%s\n' "${failures[@]}" >&2
    return 1
  fi
}

@test "secrets are neither readable nor writable" {
  assert_paths '
denied $HOME/.ssh read
denied $HOME/.ssh write
denied $HOME/.ssh/id_ed25519 read
denied $HOME/.age read
denied $HOME/.age write
denied $HOME/.gnupg read
denied $HOME/.gnupg write
'
}

@test "the dotfiles repo is read-only" {
  assert_paths '
allowed $HOME/.oroshi read
denied $HOME/.oroshi write
denied $HOME/.oroshi/private/config/ai/nono/oroshi.json write
'
}

@test "work areas are writable" {
  assert_paths '
allowed $HOME/local/www/worktrees readwrite
allowed $HOME/local/www/plans readwrite
allowed $HOME/local/tmp/oroshi readwrite
allowed /tmp readwrite
allowed $HOME/.claude readwrite
allowed $HOME/.claude.json readwrite
allowed $HOME/.yarn/berry readwrite
'
}

@test "toolchains are readable but not writable" {
  assert_paths '
allowed $HOME/.nvm/versions/node read
denied $HOME/.nvm/versions/node write
allowed $HOME/.local/share/pipx read
denied $HOME/.local/share/pipx write
allowed $HOME/.gvm read
denied $HOME/.gvm write
allowed $HOME/.config/git read
denied $HOME/.config/git write
'
}

@test "shell startup files are readable but not writable" {
  assert_paths '
allowed $HOME/.oroshi/tools/term/zsh/config/zshrc.zsh read
denied $HOME/.oroshi/tools/term/zsh/config/zshrc.zsh write
'
}

@test "unlisted home folders are not accessible" {
  assert_paths '
denied $HOME/Documents read
denied $HOME/Downloads write
denied /etc/shadow read
'
}

@test "git is allowed from the session" {
  [[ "$(why --command git)" == "allowed" ]]
}

@test "ssh is denied from the session but allowed from git" {
  [[ "$(why --command ssh)" == "denied" ]]
  [[ "$(why --command ssh --caller git)" == "allowed" ]]
}

@test "known API hosts are reachable" {
  [[ "$(why --host github.com)" == "allowed" ]]
}
