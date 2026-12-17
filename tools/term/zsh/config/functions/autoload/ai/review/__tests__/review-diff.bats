bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
  # Resolve review-diff from this worktree, not the deployed checkout
  bats_disable_worktree_aware
  echo "initial content" > "$BATS_GIT_DIR/tracked.txt"
  bats_git add tracked.txt
  bats_git commit --quiet --message "add tracked"
}

@test "0-arg, clean tree: exits 0 with empty output" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "0-arg, modified tracked file: stdout contains diff hunk" {
  cd "$BATS_GIT_DIR"
  echo "modified content" >> tracked.txt
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" == *"modified content"* ]]
}

@test "0-arg, untracked file: stdout contains new-file diff block" {
  cd "$BATS_GIT_DIR"
  echo "new file content" > new-file.txt
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" == *"new file mode"* ]]
}

@test "0-arg, untracked file: diff paths are relative to repo root, not absolute" {
  cd "$BATS_GIT_DIR"
  mkdir -p subdir
  echo "new file content" > subdir/new-file.txt
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"$BATS_GIT_DIR"* ]]
  [[ "$output" == *"subdir/new-file.txt"* ]]
}

@test "0-arg, staged file: stdout contains staged hunk" {
  cd "$BATS_GIT_DIR"
  echo "staged content" >> tracked.txt
  git add tracked.txt
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" == *"staged content"* ]]
}

@test "1-arg branch, self-review: stdout contains feature commit and diff --git line" {
  cd "$BATS_GIT_DIR"
  git checkout -b feature-branch
  echo "feature content" > feature.txt
  git add feature.txt
  git commit --message "feat: add feature.txt"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff feature-branch"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: add feature.txt"* ]]
  [[ "$output" == *"diff --git"* ]]
}

@test "1-arg SHA: stdout contains the commit message and a diff --git line" {
  cd "$BATS_GIT_DIR"
  echo "sha content" > sha-file.txt
  git add sha-file.txt
  git commit --message "feat: add sha-file.txt"
  local sha="$(git rev-parse HEAD)"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff $sha"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: add sha-file.txt"* ]]
  [[ "$output" == *"diff --git"* ]]
}

@test "range: shows log and diff without calling rtk" {
  cd "$BATS_GIT_DIR"
  local shaA="$(git rev-parse HEAD)"
  git checkout -b feature-branch
  echo "feature content" > feature.txt
  git add feature.txt
  git commit --message "feat: commit C"

  rtk() { touch "$BATS_TMP_DIR/rtk-called"; }
  bats_mock rtk

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${shaA}..feature-branch"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: commit C"* ]]
  [[ "$output" == *"diff --git"* ]]
  [[ ! -e "$BATS_TMP_DIR/rtk-called" ]]
}

@test "1-arg dotdot range: stdout contains range commits and diff --git line; out-of-range commits absent" {
  cd "$BATS_GIT_DIR"
  local shaA="$(git rev-parse HEAD)"
  echo "main content" > main-only.txt
  git add main-only.txt
  git commit --message "main: commit B"
  git checkout -b feature-branch "$shaA"
  echo "feature content" > feature.txt
  git add feature.txt
  git commit --message "feat: commit C"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${shaA}..feature-branch"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: commit C"* ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" != *"main: commit B"* ]]
}

@test "1-arg worktree: shows all commits and diff since worktree was created" {
  bats_git_worktree 'fix/bug'
  cd "${BATS_GIT_WORKTREES}my-repo--fix-bug"
  echo "feature content" > feature.txt
  git add feature.txt
  git commit --message "feat: add feature.txt"

  bats_run_zsh "cd ${BATS_GIT_WORKTREES}my-repo--fix-bug && review-diff worktree"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: add feature.txt"* ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" != *"add tracked"* ]]
}

@test "1-arg branch, external review from feature branch: feature content added (+), base-only commits absent" {
  cd "$BATS_GIT_DIR"
  local mainBranch="$(git branch --show-current)"
  git checkout -b feature-branch
  echo "feature content" > feature.txt
  git add feature.txt
  git commit --message "feat: add feature.txt"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff $mainBranch"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: add feature.txt"* ]]
  [[ "$output" == *"+feature content"* ]]
  [[ "$output" != *"-feature content"* ]]
}

@test "1-arg dirty, clean tree: exits 0 with empty output" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "" ]]
}

@test "1-arg dirty, modified tracked file: stdout contains diff hunk" {
  cd "$BATS_GIT_DIR"
  echo "modified content" >> tracked.txt
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" == *"modified content"* ]]
}

@test "1-arg dirty, untracked file: stdout contains new-file diff block" {
  cd "$BATS_GIT_DIR"
  echo "new file content" > new-file.txt
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" == *"new file mode"* ]]
}

@test "1-arg branch, external review: stdout contains feature commit; main-only commits absent" {
  cd "$BATS_GIT_DIR"
  local mainBranch="$(git branch --show-current)"
  git checkout -b feature-branch
  echo "feature content" > feature.txt
  git add feature.txt
  git commit --message "feat: add feature.txt"
  git checkout "$mainBranch"
  echo "main content" > main-only.txt
  git add main-only.txt
  git commit --message "main: main-only commit"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff feature-branch"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: add feature.txt"* ]]
  [[ "$output" == *"diff --git"* ]]
  [[ "$output" != *"main: main-only commit"* ]]
}

# --- Buckets and submodules ---

# Adds a submodule `private` to the repo, then moves it by one commit:
#   SUB_FIRST   recorded when the submodule is added
#   SUB_SECOND  recorded by the later commit "move submodule"
# BASE_COMMIT is the main commit before the submodule existed,
# ADDED_COMMIT the main commit that added it.
add_moved_submodule() {
  export GIT_AUTHOR_NAME="Test"
  export GIT_AUTHOR_EMAIL="test@test.com"
  export GIT_COMMITTER_NAME="Test"
  export GIT_COMMITTER_EMAIL="test@test.com"
  BASE_COMMIT="$(bats_git rev-parse HEAD)"
  bats_git_submodule "$BATS_GIT_DIR" 'private'
  ADDED_COMMIT="$(bats_git rev-parse HEAD)"
  SUB_FIRST="$(git -C "$BATS_GIT_DIR/private" rev-parse HEAD)"

  echo "secret" > "$BATS_GIT_DIR/private/secret.txt"
  git -C "$BATS_GIT_DIR/private" add secret.txt
  git -C "$BATS_GIT_DIR/private" commit --quiet --message "sub: add secret"
  SUB_SECOND="$(git -C "$BATS_GIT_DIR/private" rev-parse HEAD)"
  bats_git add private
  bats_git commit --quiet --message "move submodule"
}

@test "range: main bucket header is the plain repo name" {
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff HEAD^..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## my-repo"$'\n'* ]]
  [[ "$output" != *"(submodule)"* ]]
}

@test "range: repo without submodules gets commit list, diffstat and diff" {
  bats_git commit --quiet --allow-empty --message "noop"
  echo "more" >> "$BATS_GIT_DIR/tracked.txt"
  bats_git commit --quiet --all --message "feat: more"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff HEAD~2..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"feat: more"* ]]
  [[ "$output" == *"tracked.txt |"* ]]
  [[ "$output" == *"+more"* ]]
}

@test "range: submodule change appears in its own bucket with commits, diffstat and diff" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${ADDED_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"sub: add secret"* ]]
  [[ "$output" == *"secret.txt |"* ]]
  [[ "$output" == *"+secret"* ]]
}

@test "range: main output has no Subproject commit lines" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${ADDED_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"Subproject commit"* ]]
}

@test "range: submodule bucket lists only commits inside the range" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${ADDED_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"$(git -C "$BATS_GIT_DIR/private" log --format=%h --max-count=1 "$SUB_FIRST")"* ]]
}

@test "range: submodule that did not move prints no bucket" {
  add_moved_submodule
  echo "unrelated" > "$BATS_GIT_DIR/other.txt"
  bats_git add other.txt
  bats_git commit --quiet --message "unrelated commit"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff HEAD~1..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"unrelated commit"* ]]
  [[ "$output" != *"(submodule)"* ]]
}

@test "range: submodule new in the range prints its history up to the recorded commit" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${BASE_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"init"* ]]
  [[ "$output" == *"sub: add secret"* ]]
  [[ "$output" == *"+secret"* ]]
}

@test "range: main bucket comes before submodule buckets" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${BASE_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## my-repo"$'\n'*$'\n'"## private (submodule)"$'\n'* ]]
}

@test "range: nested submodule appears in its own bucket" {
  add_moved_submodule
  bats_git_submodule "$BATS_GIT_DIR/private" 'deep'
  git -C "$BATS_GIT_DIR/private" submodule --quiet update --init
  bats_git add private
  bats_git commit --quiet --message "move private to include deep"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff HEAD~1..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"## private/deep (submodule)"* ]]
}

@test "range: uninitialized submodule is ignored" {
  add_moved_submodule
  git -C "$BATS_GIT_DIR" submodule deinit --force private > /dev/null 2>&1
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${ADDED_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"(submodule)"* ]]
}

@test "SHA: includes submodule changes" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff $(bats_git rev-parse HEAD)"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"+secret"* ]]
}

@test "branch: includes submodule changes" {
  bats_git checkout --quiet -b feature-branch
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff feature-branch"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"+secret"* ]]
}

@test "worktree: includes submodule changes" {
  bats_git_worktree 'fix/bug'
  local worktree="${BATS_GIT_WORKTREES}my-repo--fix-bug"
  git -C "$worktree" config user.email "test@test.com"
  git -C "$worktree" config user.name "Test"
  bats_git_submodule "$worktree" 'private'
  echo "secret" > "$worktree/private/secret.txt"
  git -C "$worktree/private" add secret.txt
  git -C "$worktree/private" commit --quiet --message "sub: add secret"
  git -C "$worktree" add private
  git -C "$worktree" commit --quiet --message "move submodule"

  bats_run_zsh "cd $worktree && review-diff worktree"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"+secret"* ]]
}

@test "range: nested submodule of a submodule new in the range appears in its own bucket" {
  add_moved_submodule
  bats_git_submodule "$BATS_GIT_DIR/private" 'deep'
  git -C "$BATS_GIT_DIR/private" submodule --quiet update --init
  bats_git add private
  bats_git commit --quiet --message "move private to include deep"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff ${BASE_COMMIT}..HEAD"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"## private/deep (submodule)"* ]]
}

# --- Dirty mode and submodules ---

@test "dirty: main bucket has a header and an empty commit list" {
  echo "modified content" >> "$BATS_GIT_DIR/tracked.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## my-repo"$'\n'* ]]
  [[ "$output" != *"add tracked"* ]]
  [[ "$output" == *"tracked.txt |"* ]]
}

@test "dirty: untracked file inside a submodule appears in the submodule bucket" {
  add_moved_submodule
  echo "scratch" > "$BATS_GIT_DIR/private/scratch.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"scratch.txt |"* ]]
  [[ "$output" == *"+scratch"* ]]
}

@test "dirty: untracked file inside a submodule new in the parent appears" {
  add_moved_submodule
  bats_git reset --quiet --soft "$BASE_COMMIT"
  echo "scratch" > "$BATS_GIT_DIR/private/scratch.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"+secret"* ]]
  [[ "$output" == *"+scratch"* ]]
}

@test "dirty: uncommitted modification inside a submodule appears" {
  add_moved_submodule
  echo "changed" >> "$BATS_GIT_DIR/private/secret.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff dirty"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"+changed"* ]]
}

@test "dirty: commit made in a submodule but not recorded in the parent appears in its commit list" {
  add_moved_submodule
  echo "unrecorded" > "$BATS_GIT_DIR/private/unrecorded.txt"
  git -C "$BATS_GIT_DIR/private" add unrecorded.txt
  git -C "$BATS_GIT_DIR/private" commit --quiet --message "sub: unrecorded commit"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private (submodule)"* ]]
  [[ "$output" == *"sub: unrecorded commit"* ]]
  [[ "$output" == *"+unrecorded"* ]]
  [[ "$output" != *"sub: add secret"* ]]
}

@test "dirty: clean submodule prints no bucket" {
  add_moved_submodule
  echo "modified content" >> "$BATS_GIT_DIR/tracked.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"(submodule)"* ]]
}

@test "dirty: clean tree with a clean submodule prints nothing" {
  add_moved_submodule
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

@test "dirty: main output has no Subproject commit lines" {
  add_moved_submodule
  echo "scratch" > "$BATS_GIT_DIR/private/scratch.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"Subproject commit"* ]]
}

@test "dirty: nested submodule change appears in its own bucket" {
  add_moved_submodule
  bats_git_submodule "$BATS_GIT_DIR/private" 'deep'
  git -C "$BATS_GIT_DIR/private" submodule --quiet update --init
  bats_git add private
  bats_git commit --quiet --message "move private to include deep"
  echo "scratch" > "$BATS_GIT_DIR/private/deep/scratch.txt"

  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"## private/deep (submodule)"* ]]
  [[ "$output" == *"+scratch"* ]]
}

@test "dirty: main bucket comes before submodule buckets" {
  add_moved_submodule
  echo "modified content" >> "$BATS_GIT_DIR/tracked.txt"
  echo "scratch" > "$BATS_GIT_DIR/private/scratch.txt"
  bats_run_zsh "cd $BATS_GIT_DIR && review-diff"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "## my-repo"$'\n'*$'\n'"## private (submodule)"$'\n'* ]]
}
