bats_load_library 'helper'

setup() {
  # The blog repository is a git repo with a src/posts folder
  bats_git_dir 'blog'
  mkdir --parents "$BATS_GIT_DIR/src/posts"

  # Outside the blog repository, the blog project path is used
  eval "project-path() { echo '$BATS_GIT_DIR'; }"
  bats_mock project-path
}

@test "creates the work folder and the images folder" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  [[ -d "$BATS_GIT_DIR/tmp/blog-writer/my-article" ]]
  [[ -d "$BATS_GIT_DIR/src/img/files/my-article" ]]
}

@test "prints JSON with the folder, brief, interview, draft and images paths" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  local folder="$BATS_GIT_DIR/tmp/blog-writer/my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.folder' "$folder"
  expect_json '.brief' "$folder/brief.md"
  expect_json '.interview' "$folder/interview.md"
  expect_json '.images' "$BATS_GIT_DIR/src/img/files/my-article"
}

@test "the draft is a dated post in src/posts" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  local today="$(date --iso-8601)"
  [[ "$draft" == "$BATS_GIT_DIR/src/posts/$today-my-article.md" ]]
}

@test "does not create the brief, interview or draft files" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  local folder="$BATS_GIT_DIR/tmp/blog-writer/my-article"
  [[ ! -e "$folder/brief.md" ]]
  [[ ! -e "$folder/interview.md" ]]
  [[ ! -e "$draft" ]]
}

@test "works from a subfolder of the repository" {
  mkdir --parents "$BATS_GIT_DIR/src/posts/nested"
  bats_run_zsh "cd $BATS_GIT_DIR/src/posts/nested && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.folder' "$BATS_GIT_DIR/tmp/blog-writer/my-article"
}

@test "starting the same slug twice keeps existing files untouched" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  local folder="$BATS_GIT_DIR/tmp/blog-writer/my-article"
  local images="$BATS_GIT_DIR/src/img/files/my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  echo "my draft" > "$draft"
  echo "my image" > "$images/one.png"
  echo "my brief" > "$folder/brief.md"

  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$draft")" == "my draft" ]]
  [[ "$(cat "$images/one.png")" == "my image" ]]
  [[ "$(cat "$folder/brief.md")" == "my brief" ]]
}

@test "starting the same slug twice prints the same paths" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  local first="$output"

  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  [[ "$output" == "$first" ]]
}

@test "reopens the post that already exists for the slug, whatever its date" {
  echo "old draft" > "$BATS_GIT_DIR/src/posts/2020-01-02-my-article.md"

  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.draft' "$BATS_GIT_DIR/src/posts/2020-01-02-my-article.md"
}

@test "does not reopen a post whose slug only ends the same way" {
  echo "other" > "$BATS_GIT_DIR/src/posts/2020-01-02-other-my-article.md"

  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start my-article"
  local draft="$(echo "$output" | jq --raw-output '.draft')"
  [[ "$draft" == "$BATS_GIT_DIR/src/posts/$(date --iso-8601)-my-article.md" ]]
}

@test "different slugs get different folders" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start first-article"
  local first="$(echo "$output" | jq --raw-output '.folder')"

  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start second-article"
  local second="$(echo "$output" | jq --raw-output '.folder')"

  [[ "$first" != "$second" ]]
  [[ -d "$first" ]]
  [[ -d "$second" ]]
}

@test "writes in the blog project when run outside any repository" {
  local elsewhere="$BATS_TMP_DIR/elsewhere"
  mkdir --parents "$elsewhere"
  bats_run_zsh "cd $elsewhere && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.folder' "$BATS_GIT_DIR/tmp/blog-writer/my-article"
  expect_json '.images' "$BATS_GIT_DIR/src/img/files/my-article"
  [[ ! -e "$elsewhere/tmp" ]]
}

@test "writes in the blog project when run in another git repository" {
  local blog="$BATS_GIT_DIR"
  bats_git_dir 'other'
  local other="$BATS_GIT_DIR"
  bats_run_zsh "cd $other && blog-writer-start my-article"
  [[ "$status" -eq 0 ]]
  expect_json '.folder' "$blog/tmp/blog-writer/my-article"
  [[ ! -e "$other/tmp" ]]
}

@test "fails with a usage message when no slug is given" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Usage"* ]]
}

@test "fails when the slug contains a path separator" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start a/b"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid slug"* ]]
  [[ ! -e "$BATS_GIT_DIR/tmp/blog-writer/a" ]]
}

@test "fails when the slug starts with a dot" {
  bats_run_zsh "cd $BATS_GIT_DIR && blog-writer-start ..hidden"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"Invalid slug"* ]]
}
