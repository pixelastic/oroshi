bats_load_library 'helper'

setup() {
  # The blog repository is a git repo, and the work happens in a linked Worktree of it
  bats_git_dir 'blog'
  BLOG="$BATS_GIT_DIR"
  WORKTREE="$(bats_git_worktree 'my-article')"
  mkdir --parents "$WORKTREE/src/posts"

  # The blog project path points to the blog repository
  eval "project-path() { echo '$BLOG'; }"
  bats_mock project-path
  bats_disable_worktree_aware

  # Registry of the blog topics, in a sandboxed state folder
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR/state"
  REGISTRY="$BATS_TMP_DIR/state/claude/blog-topic/topics.json"
}

# Write a registry with one chosen slug
registry_with_chosen() {
  mkdir --parents "$(dirname "$REGISTRY")"
  jq \
    --null-input \
    --arg slug "$1" \
    --arg archive "$2" \
    '{chosen: {($slug): {project: "oroshi", date: "2026-08-25", archive: $archive}}, ignored: {}}' \
    >"$REGISTRY"
}

@test "guard: fails outside any git repository and writes nothing" {
  local elsewhere="$BATS_TMP_DIR/elsewhere"
  mkdir --parents "$elsewhere"
  bats_run_zsh "cd $elsewhere && blog-writer-start my-article"
  [[ "$status" -eq 1 ]]
  [[ -z "$(ls --almost-all "$elsewhere")" ]]
  [[ ! -e "$BLOG/tmp" ]]
}

@test "guard: fails inside another repository and writes nothing" {
  bats_git_dir 'other'
  local other="$BATS_GIT_DIR"
  bats_run_zsh "cd $other && blog-writer-start my-article"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$other/tmp" ]]
  [[ ! -e "$BLOG/tmp" ]]
}

@test "guard: fails inside a linked Worktree of another repository and writes nothing" {
  bats_git_dir 'other'
  local otherWorktree="$(bats_git_worktree 'other-branch')"
  bats_run_zsh "cd $otherWorktree && blog-writer-start my-article"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$otherWorktree/tmp" ]]
  [[ ! -e "$BLOG/tmp" ]]
}

@test "guard: fails inside the main checkout of the blog and writes nothing" {
  mkdir --parents "$BLOG/src/posts"
  bats_run_zsh "cd $BLOG && blog-writer-start my-article"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$BLOG/tmp" ]]
  [[ ! -e "$BLOG/src/img" ]]
}

@test "guard: the error tells to create a Worktree of the blog repository" {
  bats_run_zsh "cd $BLOG && blog-writer-start my-article"
  [[ "$output" == *"Worktree of the blog repository"* ]]
}

@test "creates the work folder and the images folder" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  [[ -d "$WORKTREE/tmp/blog-writer/my-article" ]]
  [[ -d "$WORKTREE/src/img/files/my-article" ]]
}

@test "prints JSON with the folder, brief, interview, draft and images paths" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  local folder="$WORKTREE/tmp/blog-writer/my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.folder' "$folder"
  expect_json '.brief' "$folder/brief.md"
  expect_json '.interview' "$folder/interview.md"
  expect_json '.images' "$WORKTREE/src/img/files/my-article"
}

@test "the draft is a dated post in src/posts" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  local today="$(date --iso-8601)"
  [[ "$draft" == "$WORKTREE/src/posts/$today-my-article.md" ]]
}

@test "does not create the brief, interview or draft files" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  local folder="$WORKTREE/tmp/blog-writer/my-article"
  [[ ! -e "$folder/brief.md" ]]
  [[ ! -e "$folder/interview.md" ]]
  [[ ! -e "$draft" ]]
}

@test "works from a subfolder of the Worktree" {
  mkdir --parents "$WORKTREE/src/posts/nested"
  bats_run_zsh "cd $WORKTREE/src/posts/nested && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.folder' "$WORKTREE/tmp/blog-writer/my-article"
}

@test "starting the same slug twice keeps existing files untouched" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  local folder="$WORKTREE/tmp/blog-writer/my-article"
  local images="$WORKTREE/src/img/files/my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  echo "my draft" > "$draft"
  echo "my image" > "$images/one.png"
  echo "my brief" > "$folder/brief.md"

  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$draft")" == "my draft" ]]
  [[ "$(cat "$images/one.png")" == "my image" ]]
  [[ "$(cat "$folder/brief.md")" == "my brief" ]]
}

@test "starting the same slug twice prints the same paths" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  local first="$output"

  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$output" == "$first" ]]
}

@test "reopens the post that already exists for the slug, whatever its date" {
  echo "old draft" > "$WORKTREE/src/posts/2020-01-02-my-article.md"

  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.draft' "$WORKTREE/src/posts/2020-01-02-my-article.md"
}

@test "does not reopen a post whose slug only ends the same way" {
  echo "other" > "$WORKTREE/src/posts/2020-01-02-other-my-article.md"

  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  [[ "$draft" == "$WORKTREE/src/posts/$(date --iso-8601)-my-article.md" ]]
}

@test "different slugs get different folders" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start first-article"
  local first="$(echo "$output" | jq --raw-output '.folder')"

  bats_run_zsh "cd $WORKTREE && blog-writer-start second-article"
  local second="$(echo "$output" | jq --raw-output '.folder')"

  [[ "$first" != "$second" ]]
  [[ -d "$first" ]]
  [[ -d "$second" ]]
}

@test "source is the archive path when the slug is in chosen" {
  registry_with_chosen "my-article" "/archives/2026-08-25_17-00_oroshi--my-article"
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.source' "/archives/2026-08-25_17-00_oroshi--my-article"
}

@test "source is empty when the slug is missing from the registry" {
  registry_with_chosen "other-article" "/archives/2026-08-25_17-00_oroshi--other-article"
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.source' ""
}

@test "source is empty when the registry file is missing" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.source' ""
}

@test "fails with a usage message when no slug is given" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "fails when the slug contains a path separator" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start a/b"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid slug"* ]]
  [[ ! -e "$WORKTREE/tmp/blog-writer/a" ]]
}

@test "fails when the slug starts with a dot" {
  bats_run_zsh "cd $WORKTREE && blog-writer-start ..hidden"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid slug"* ]]
}
