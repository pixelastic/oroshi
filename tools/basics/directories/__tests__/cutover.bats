bats_load_library 'helper'

setup() {
  bats_tmp_dir
  export HOME="$BATS_TMP_DIR/home"
  LOCAL="$HOME/local"
  CUTOVER="$BATS_TEST_DIRNAME/../cutover"

  # Fake ~/local with the old layout: etc and src entries, a bin symlink into
  # each, a plan, an oroshi state entry and one project
  mkdir -p "$LOCAL"/{bin,etc,src,tmp/oroshi/claude,www/plans/foo,www/worktrees,www/clone,www/posts,www/sandbox-test}
  mkdir -p "$LOCAL/etc/calibre" "$LOCAL/src/fzf" "$LOCAL/src/argos"
  mkdir -p "$LOCAL/www/clone/some-repo" "$LOCAL/www/talks"
  touch "$LOCAL/etc/calibre/calibre" "$LOCAL/src/fzf/fzf" "$LOCAL/src/argos/readme"
  ln -s "$LOCAL/etc/calibre/calibre" "$LOCAL/bin/calibre"
  ln -s ../src/fzf/fzf "$LOCAL/bin/fzf"
  ln -s /usr/bin/env "$LOCAL/bin/env"
  echo plan >"$LOCAL/www/plans/foo/PRD.md"
  echo dump >"$LOCAL/tmp/oroshi/claude/dump.md"

  # A real repo in www/projects with a linked worktree in www/worktrees
  bats_git_dir 'home/local/www/projects/app'
  bats_git worktree add --quiet -b feat "$LOCAL/www/worktrees/app--feat"
  echo archived >"$LOCAL/www/worktrees/_ARCHIVES.txt"

  # Fake oroshi checkout holding the files that name the old paths
  ROOT="$HOME/.oroshi"
  mkdir -p "$ROOT/tools/term/zsh/config" "$ROOT/private/tools/term/nono/config/profiles/src/concerns"
  cat >"$ROOT/tools/term/zsh/config/zshenv-guest.zsh" <<'EOF'
export OROSHI_FOLDER_STATE="$HOME/local/tmp/oroshi"
EOF
  cat >"$ROOT/tools/term/zsh/config/zshenv-host.zsh" <<'EOF'
export OROSHI_FOLDER_WORKTREES="${MOCK_OROSHI_FOLDER_WORKTREES:-$HOME/local/www/worktrees}"
export OROSHI_FOLDER_PLANS="${MOCK_OROSHI_FOLDER_PLANS:-$HOME/local/www/plans}"
EOF
  cat >"$ROOT/private/tools/term/nono/config/profiles/src/oroshi.jsonc" <<'EOF'
    "allow": [
      "$HOME/local/www/worktrees",
      "$HOME/local/www/plans",
      "$HOME/local/tmp/oroshi",
      "/tmp"
    ],
EOF
  cat >"$ROOT/private/tools/term/nono/config/profiles/src/concerns/git.jsonc" <<'EOF'
                "$HOME/local/www/worktrees",
                "$HOME/local/www/plans",
                "/tmp/sandbox"
EOF

  # Fake helpers: no process runs by default, and kitty is not running
  FAKE_BIN="$BATS_TMP_DIR/fake-bin"
  mkdir -p "$FAKE_BIN"
  printf '#!/bin/sh\n[ -n "$FAKE_CLAUDE_CWD" ] && echo 4242\nexit 0\n' >"$FAKE_BIN/process-find"
  printf '#!/bin/sh\necho "$FAKE_CLAUDE_CWD"\n' >"$FAKE_BIN/process-cwd"
  printf '#!/bin/sh\nexit 1\n' >"$FAKE_BIN/kitty-is-running"
  chmod +x "$FAKE_BIN"/*
  export PATH="$FAKE_BIN:$PATH"
}

snapshot() {
  find "$HOME" -printf '%p %l %s\n' | sort
}

@test "dry-run prints the actions and changes nothing on disk" {
  before="$(snapshot)"

  run "$CUTOVER" --dry-run
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"worktree move"* ]]
  [[ "$output" == *"calibre"* ]]
  [[ "$(snapshot)" = "$before" ]]
}

@test "real run moves the worktree and git still resolves it" {
  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ -f "$LOCAL/worktrees/app--feat/.git" ]]
  [[ ! -e "$LOCAL/www" ]]

  worktrees="$(git -C "$LOCAL/dev/projects/app" worktree list --porcelain)"
  [[ "$worktrees" == *"worktree $LOCAL/worktrees/app--feat"* ]]
  [[ "$worktrees" != *prunable* ]]
  [[ "$(git -C "$LOCAL/worktrees/app--feat" rev-parse --abbrev-ref HEAD)" = "feat" ]]
}

@test "real run keeps a worktree with a submodule working" {
  bats_git_submodule "$LOCAL/www/projects/app" private
  git -C "$LOCAL/www/worktrees/app--feat" merge --quiet main
  git -C "$LOCAL/www/worktrees/app--feat" \
    -c protocol.file.allow=always submodule update --init --quiet

  run "$CUTOVER"
  [[ "$status" -eq 0 ]]

  [[ "$(git -C "$LOCAL/worktrees/app--feat" worktree list | wc --lines)" -eq 2 ]]
  run git -C "$LOCAL/worktrees/app--feat/private" status --short
  [[ "$status" -eq 0 ]]
}

@test "real run moves plans and oroshi state to state" {
  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ -f "$LOCAL/state/plans/foo/PRD.md" ]]
  [[ -f "$LOCAL/state/claude/dump.md" ]]
  [[ ! -e "$LOCAL/tmp/oroshi" ]]
}

@test "real run re-points the symlinks of bin" {
  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ "$(readlink "$LOCAL/bin/calibre")" = "$LOCAL/opt/calibre/calibre" ]]
  [[ "$(readlink "$LOCAL/bin/fzf")" = "../opt/fzf/fzf" ]]
  [[ "$(readlink "$LOCAL/bin/env")" = "/usr/bin/env" ]]
  [[ -e "$LOCAL/bin/calibre" ]]
  [[ -e "$LOCAL/bin/fzf" ]]
}

@test "real run moves etc and src entries following the mapping" {
  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ -f "$LOCAL/opt/calibre/calibre" ]]
  [[ -f "$LOCAL/opt/fzf/fzf" ]]
  [[ -f "$LOCAL/clone/argos/readme" ]]
  [[ ! -e "$LOCAL/etc" ]]
  [[ ! -e "$LOCAL/src" ]]
}

@test "real run keeps the most recent copy of a plugin present in etc and src" {
  mkdir -p "$LOCAL/etc/zsh-completions" "$LOCAL/src/zsh-completions"
  echo old >"$LOCAL/etc/zsh-completions/marker"
  echo new >"$LOCAL/src/zsh-completions/marker"
  touch --date '2025-01-01' "$LOCAL/etc/zsh-completions/marker"
  touch --date '2026-01-01' "$LOCAL/src/zsh-completions/marker"

  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ "$(<"$LOCAL/opt/zsh-completions/marker")" = "new" ]]
  [[ ! -e "$LOCAL/etc" ]]
  [[ ! -e "$LOCAL/src" ]]
}

@test "real run moves clone and dev folders and drops the empty ones" {
  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ -d "$LOCAL/clone/some-repo" ]]
  [[ -d "$LOCAL/dev/talks" ]]
  [[ -d "$LOCAL/dev/projects/app" ]]
  [[ ! -e "$LOCAL/www/posts" ]]
  [[ ! -e "$LOCAL/www/sandbox-test" ]]
}

@test "real run changes the variables and the base profile" {
  run "$CUTOVER"
  [[ "$status" -eq 0 ]]

  guest="$(<"$ROOT/tools/term/zsh/config/zshenv-guest.zsh")"
  host="$(<"$ROOT/tools/term/zsh/config/zshenv-host.zsh")"
  [[ "$guest" == *'OROSHI_FOLDER_STATE="$HOME/local/state"'* ]]
  [[ "$host" == *'$HOME/local/worktrees}'* ]]
  [[ "$host" == *'$HOME/local/state/plans}'* ]]

  base="$(<"$ROOT/private/tools/term/nono/config/profiles/src/oroshi.jsonc")"
  [[ "$base" != *"local/www"* ]]
  [[ "$base" != *"local/tmp/oroshi"* ]]
  [[ "$base" == *'"/tmp"'* ]]

  git="$(<"$ROOT/private/tools/term/nono/config/profiles/src/concerns/git.jsonc")"
  [[ "$git" != *"local/www"* ]]
  [[ "$git" == *'$HOME/local/worktrees'* ]]
}

@test "refuses to run when a claude session runs in a worktree" {
  before="$(snapshot)"
  export FAKE_CLAUDE_CWD="$LOCAL/www/worktrees/app--feat/tools"

  run "$CUTOVER"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"app--feat"* ]]
  [[ "$(snapshot)" = "$before" ]]
}

@test "refuses to run when a kitty window sits in a worktree" {
  before="$(snapshot)"
  printf '#!/bin/sh\nexit 0\n' >"$FAKE_BIN/kitty-is-running"
  printf '#!/bin/sh\necho %s\n' \
    "'[{\"tabs\":[{\"windows\":[{\"cwd\":\"$LOCAL/www/worktrees/app--feat\"}]}]}]'" \
    >"$FAKE_BIN/kitty-remote"
  chmod +x "$FAKE_BIN"/*

  run "$CUTOVER"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"app--feat"* ]]
  [[ "$(snapshot)" = "$before" ]]
}

@test "stops on the first error and names what was moved" {
  # opt/calibre exists, so moving etc/calibre fails
  mkdir -p "$LOCAL/opt/calibre"

  run "$CUTOVER"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"calibre"* ]]
  [[ "$output" == *"app--feat"* ]]
  [[ -f "$LOCAL/worktrees/app--feat/.git" ]]
  [[ -f "$LOCAL/etc/calibre/calibre" ]]
  [[ -d "$LOCAL/www/talks" ]]
}

@test "leaves a non-empty old folder in place and reports it" {
  echo todo >"$LOCAL/www/todo.md"

  run "$CUTOVER"
  [[ "$status" -eq 0 ]]
  [[ -f "$LOCAL/www/todo.md" ]]
  [[ "$output" == *"todo.md"* ]]
}
