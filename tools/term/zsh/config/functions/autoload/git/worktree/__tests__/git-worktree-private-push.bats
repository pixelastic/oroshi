bats_load_library 'helper'

# Add a submodule backed by a bare remote, so that pushes to it are accepted
add_submodule() {
  local name="$1"
  local remote="$BATS_TMP_DIR/${name}-remote.git"
  local seed="$BATS_TMP_DIR/${name}-seed"

  git init --bare --quiet --initial-branch=main "$remote"
  git clone --quiet "$remote" "$seed" 2>/dev/null
  git -C "$seed" commit --allow-empty --quiet --message="init"
  git -C "$seed" push --quiet origin main 2>/dev/null

  bats_git -c protocol.file.allow=always submodule add --quiet "$remote" "$name"
  bats_git commit --quiet --message="add submodule ${name}"
  git -C "$BATS_GIT_DIR/$name" config user.email "bats@oroshi"
  git -C "$BATS_GIT_DIR/$name" config user.name "Bats"
}

# Add a local-only commit to a submodule
commit_in() {
  git -C "$BATS_GIT_DIR/$1" commit --allow-empty --quiet --message="${2:-local work}"
}

setup() {
  bats_git_dir 'my-repo'
  bats_git remote add origin git@github.com:pixelastic/oroshi.git
  add_submodule private
}

@test "succeeds without pushing when private is identical to its remote" {
  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "pushes the private commits when private is ahead" {
  commit_in private
  local localHead="$(git -C "$BATS_GIT_DIR/private" rev-parse HEAD)"

  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_TMP_DIR/private-remote.git" rev-parse main)" == "$localHead" ]]
}

@test "fails with a message when private has diverged" {
  commit_in private
  # Another clone pushes a commit that private does not have
  local other="$BATS_TMP_DIR/private-other"
  git clone --quiet "$BATS_TMP_DIR/private-remote.git" "$other" 2>/dev/null
  git -C "$other" -c user.email=bats@oroshi -c user.name=Bats \
    commit --allow-empty --quiet --message="remote work"
  git -C "$other" push --quiet origin main 2>/dev/null
  git -C "$BATS_GIT_DIR/private" fetch --quiet

  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 1 ]]
  [[ "$output" == "✘ private could not be pushed (diverged)" ]]
}

@test "fails with a message when the push is rejected" {
  commit_in private
  # The remote refuses every push
  printf '#!/bin/sh\nexit 1\n' > "$BATS_TMP_DIR/private-remote.git/hooks/pre-receive"
  chmod +x "$BATS_TMP_DIR/private-remote.git/hooks/pre-receive"

  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"✘ private could not be pushed (push failed)"* ]]
}

@test "succeeds without action when the repo is not oroshi" {
  commit_in private
  local remoteHead="$(git -C "$BATS_TMP_DIR/private-remote.git" rev-parse main)"
  bats_git remote set-url origin git@github.com:someone/else.git

  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_TMP_DIR/private-remote.git" rev-parse main)" == "$remoteHead" ]]
}

@test "succeeds without action when there is no private submodule" {
  bats_git_dir 'other-repo'
  bats_git remote add origin git@github.com:pixelastic/oroshi.git

  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "does not push other submodules" {
  add_submodule other
  commit_in other
  local remoteHead="$(git -C "$BATS_TMP_DIR/other-remote.git" rev-parse main)"

  bats_run_zsh "git-worktree-private-push $BATS_GIT_DIR"
  [[ "$status" -eq 0 ]]
  [[ "$(git -C "$BATS_TMP_DIR/other-remote.git" rev-parse main)" == "$remoteHead" ]]
}
