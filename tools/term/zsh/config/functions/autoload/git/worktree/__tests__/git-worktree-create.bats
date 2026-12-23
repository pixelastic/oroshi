bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
  export MOCK_OROSHI_FOLDER_WORKTREES="$BATS_TMP_DIR/worktrees"
  mkdir -p "$MOCK_OROSHI_FOLDER_WORKTREES"

  # Mocked OROSHI_FOLDER_WORKTREES breaks worktree detection, which would fall
  # back to the main checkout's functions instead of this worktree's
  bats_disable_worktree_aware
}

@test "creates worktree directory with correct name" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/bug"
  [[ "$status" -eq 0 ]]
  [[ -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_bug" ]]
}

@test "creates the branch if it does not exist" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/new-branch"
  run git -C "$BATS_GIT_DIR" branch --list fix/new-branch
  [[ "$output" != "" ]]
}

@test "does not fail if branch already exists" {
  bats_git branch fix/existing
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/existing"
  [[ "$status" -eq 0 ]]
}

@test "cds into the created worktree" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/bug && echo \$PWD"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_bug" ]]
}

@test "is idempotent — does not fail if worktree already exists" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/bug"
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/bug"
  [[ "$status" -eq 0 ]]
}

@test "converts slashes to underscores in directory name" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create feat/some/deep-branch"
  [[ -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--feat_some_deep-branch" ]]
}

@test "returns 1 outside any git repo" {
  bats_run_zsh "cd $BATS_TMP_DIR && git-worktree-create fix/bug"
  [[ "$status" -eq 1 ]]
}

@test "succeeds even when not on main" {
  bats_git checkout -b fix/current
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/other"
  [[ "$status" -eq 0 ]]
}

@test "new branch is based on main, not current branch" {
  bats_git commit --quiet --allow-empty -m "main commit"
  local mainSha
  mainSha="$(bats_git rev-parse main)"
  bats_git checkout -b fix/current
  bats_git commit --quiet --allow-empty -m "extra commit on current branch"
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/new"
  local newBranchSha
  newBranchSha="$(git -C "$BATS_GIT_DIR" rev-parse fix/new)"
  [[ "$newBranchSha" = "$mainSha" ]]
}

@test "strips leading dot from repo name in dot-prefixed repo folder" {
  bats_git_dir '.dot-repo'
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/bug"
  [[ "$status" -eq 0 ]]
  [[ -d "$MOCK_OROSHI_FOLDER_WORKTREES/dot-repo--fix_bug" ]]
}

@test "calls git-dependencies-update without origin commit" {
  git-dependencies-update() { echo "called:$*" >> "$BATS_TMP_DIR/dep-update-calls"; }
  bats_mock git-dependencies-update
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/deps"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/dep-update-calls" ]]
  # Called with no arguments (no origin commit)
  [[ "$(cat "$BATS_TMP_DIR/dep-update-calls")" == "called:" ]]
}

@test "calls prose-build when creating an oroshi worktree" {
  git-dependencies-update() { :; }
  git-worktree-is-oroshi() { return 0; }
  prose-build() { echo "called" >> "$BATS_TMP_DIR/prose-build-calls"; }
  bats_mock git-dependencies-update git-worktree-is-oroshi prose-build

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/prose"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/prose-build-calls" ]]
}

@test "does not call prose-build for a non-oroshi worktree" {
  git-dependencies-update() { :; }
  git-worktree-is-oroshi() { return 1; }
  prose-build() { echo "called" >> "$BATS_TMP_DIR/prose-build-calls"; }
  bats_mock git-dependencies-update git-worktree-is-oroshi prose-build

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/not-oroshi"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/prose-build-calls" ]]
}

@test "fails before creating anything when a submodule of main is dirty" {
  git-submodule-list-raw() { echo "private▮abc123"; }
  git-directory-dirty-count() { echo 3; }
  bats_mock git-submodule-list-raw git-directory-dirty-count

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/dirty"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"private"* ]]
  [[ "$output" == *"uncommitted changes"* ]]
  [[ ! -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_dirty" ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list fix/dirty)" == "" ]]
}

@test "fails when private cannot be pushed" {
  bats_git remote add origin git@github.com:pixelastic/oroshi.git
  git-submodule-oroshi-private-push() {
    echo "✘ private could not be pushed" >&2
    return 1
  }
  bats_mock git-submodule-oroshi-private-push

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/unpushed"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"private could not be pushed"* ]]
}

@test "leaves no branch behind when private cannot be pushed" {
  bats_git remote add origin git@github.com:pixelastic/oroshi.git
  git-submodule-oroshi-private-push() { return 1; }
  bats_mock git-submodule-oroshi-private-push

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/unpushed"
  [[ "$(git -C "$BATS_GIT_DIR" branch --list fix/unpushed)" == "" ]]
}

@test "leaves no worktree directory behind when private cannot be pushed" {
  bats_git remote add origin git@github.com:pixelastic/oroshi.git
  git-submodule-oroshi-private-push() { return 1; }
  bats_mock git-submodule-oroshi-private-push

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/unpushed"
  [[ ! -d "$MOCK_OROSHI_FOLDER_WORKTREES/oroshi--fix_unpushed" ]]
}

@test "creates the worktree when the private push succeeds" {
  bats_git remote add origin git@github.com:pixelastic/oroshi.git
  prose-build() { :; }
  git-submodule-oroshi-private-push() {
    echo "called" >> "$BATS_TMP_DIR/private-push-calls"
  }
  bats_mock prose-build git-submodule-oroshi-private-push

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/pushed"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/private-push-calls" ]]
  [[ -d "$MOCK_OROSHI_FOLDER_WORKTREES/oroshi--fix_pushed" ]]
}

@test "does not push private when the repo is not oroshi" {
  git-submodule-oroshi-private-push() {
    echo "called" >> "$BATS_TMP_DIR/private-push-calls"
  }
  bats_mock git-submodule-oroshi-private-push

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/other"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/private-push-calls" ]]
}

@test "removes the worktree and the new branch when dependencies fail" {
  git-dependencies-update() {
    echo "submodule update exploded" >&2
    return 1
  }
  bats_mock git-dependencies-update

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/broken"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"submodule update exploded"* ]]
  [[ "$output" == *"fix/broken"* ]]
  [[ ! -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_broken" ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list fix/broken)" == "" ]]
}

@test "keeps a pre-existing branch when dependencies fail" {
  bats_git branch fix/kept
  git-dependencies-update() { return 1; }
  bats_mock git-dependencies-update

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/kept"
  [[ "$status" -eq 1 ]]
  [[ ! -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_kept" ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list fix/kept)" != "" ]]
}

@test "removes the worktree when prose-build fails" {
  git-dependencies-update() { :; }
  git-worktree-is-oroshi() { return 0; }
  prose-build() { return 1; }
  bats_mock git-dependencies-update git-worktree-is-oroshi prose-build

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/prose-broken"
  [[ "$status" -eq 1 ]]
  [[ ! -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_prose-broken" ]]
}

@test "fails without creating anything when a tag has the branch name" {
  bats_git tag fix/tagged
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/tagged"
  [[ "$status" -eq 1 ]]
  [[ ! -d "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_tagged" ]]
  [[ "$(git -C "$BATS_GIT_DIR" branch --list fix/tagged)" == "" ]]
}

# ─── .ENVRC ───────────────────────────────────────────────────────────────────

@test "copies the .envrc of the main worktree into the new worktree" {
  echo "export FOO=bar" > "$BATS_GIT_DIR/.envrc"
  direnv() { :; }
  bats_mock direnv

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/envrc"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_envrc/.envrc")" == "export FOO=bar" ]]
}

@test "runs direnv allow in the new worktree after the copy" {
  echo "export FOO=bar" > "$BATS_GIT_DIR/.envrc"
  direnv() { echo "$PWD:$*:$(cat .envrc)" >> "$BATS_TMP_DIR/direnv-calls"; }
  bats_mock direnv

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/envrc"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/direnv-calls")" == "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_envrc:allow:export FOO=bar" ]]
}

@test "does not fail and does not run direnv allow when the main worktree has no .envrc" {
  direnv() { echo "called" >> "$BATS_TMP_DIR/direnv-calls"; }
  bats_mock direnv

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/no-envrc"
  [[ "$status" -eq 0 ]]
  [[ ! -f "$BATS_TMP_DIR/direnv-calls" ]]
  [[ ! -e "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_no-envrc/.envrc" ]]
}

@test "does not fail when direnv allow fails" {
  echo "export FOO=bar" > "$BATS_GIT_DIR/.envrc"
  direnv() { return 1; }
  bats_mock direnv

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/failing-direnv"
  [[ "$status" -eq 0 ]]
  [[ -f "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_failing-direnv/.envrc" ]]
}

@test "does not fail when direnv is not installed" {
  echo "export FOO=bar" > "$BATS_GIT_DIR/.envrc"

  # PATH holds a copy of /usr/bin (as symlinks) without direnv
  mkdir --parents "$BATS_TMP_DIR/bin-without-direnv"
  local binary
  for binary in /usr/bin/*; do
    [[ "${binary##*/}" == "direnv" ]] && continue
    ln --symbolic "$binary" "$BATS_TMP_DIR/bin-without-direnv/"
  done
  local otherDirs="$(tr ':' '\n' <<< "$PATH" | grep --invert-match --line-regexp --regexp=/usr/bin --regexp=/bin | paste --serial --delimiters=:)"
  PATH="$BATS_TMP_DIR/bin-without-direnv:$otherDirs" bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/no-direnv"
  [[ "$status" -eq 0 ]]
  [[ -f "$MOCK_OROSHI_FOLDER_WORKTREES/my-repo--fix_no-direnv/.envrc" ]]
}

@test "runs direnv allow once when the worktree already exists" {
  echo "export FOO=bar" > "$BATS_GIT_DIR/.envrc"
  direnv() { echo "called" >> "$BATS_TMP_DIR/direnv-calls"; }
  bats_mock direnv

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/twice"
  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/twice"
  [[ "$status" -eq 0 ]]
  [[ "$(wc --lines < "$BATS_TMP_DIR/direnv-calls")" -eq 1 ]]
}

# ─── OROSHI PRIVATE ───────────────────────────────────────────────────────────

# Turn the current repo into oroshi, with detection left unmocked
mock_oroshi_repo() {
  bats_git remote add origin git@github.com:pixelastic/oroshi.git
  git-dependencies-update() { :; }
  prose-build() { :; }
  git-submodule-oroshi-private-push() {
    echo "$OROSHI_ROOT" >> "$BATS_TMP_DIR/private-push-calls"
  }
  bats_mock git-dependencies-update prose-build git-submodule-oroshi-private-push
}

@test "pushes private when creating from the oroshi main checkout" {
  mock_oroshi_repo

  bats_run_zsh "cd $BATS_GIT_DIR && git-worktree-create fix/from-main"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/private-push-calls" ]]
}

@test "pushes the private of the main checkout when creating from a linked worktree" {
  mock_oroshi_repo
  local linked="$BATS_TMP_DIR/linked"
  bats_git worktree add --quiet -b fix/linked "$linked"

  bats_run_zsh "cd $linked && OROSHI_ROOT=$linked git-worktree-create fix/from-linked"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/private-push-calls")" == "$BATS_GIT_DIR" ]]
}
