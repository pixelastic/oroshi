bats_load_library 'helper'

setup() {
  bats_tmp_dir
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR"
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"

  # Stub the raw list to record its arguments, then print canned lines
  git-pullrequest-list-raw() {
    print -r -- "$@" >"$BATS_TMP_DIR/raw-args"
    echo "27▮Add login▮open▮2026-01-02▮tim▮https://x.io/27▮bug▯ui▮feat▮main▮success"
    echo "28▮Fix logout▮merged▮2026-01-03▮bot▮https://x.io/28▮▮fix▮main▮"
  }
  git-directory-is-github() { return 0; }
  git-pullrequest-count() { echo "5"; }
  git-github-project() { echo "pixelastic/my-repo"; }
  date-relative() { echo "2 days ago"; }
  bats_mock git-pullrequest-list-raw git-directory-is-github git-pullrequest-count git-github-project date-relative

  # Print the list with hyperlinks and colors removed. Hyperlinks go first,
  # because text-ansi-remove misreads a backslash followed by a letter
  PLAIN_LIST="git-pullrequest-list | sed 's/\x1b\]8;;[^\x1b]*\x1b\\\\//g' | text-ansi-remove"
}

# Print a zsh command that prints the glyph of a theme icon
icon() {
  echo "icons-load-definitions; printf '%s' \"\$ICONS[git-$1]\""
}

@test "passes the flags to the raw list as received" {
  bats_run_zsh "git-pullrequest-list --state merged --repo pixelastic/imoen"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/raw-args")" == "--state merged --repo pixelastic/imoen" ]]
}

@test "prints one row per pull request, with columns in order" {
  bats_run_zsh "$(icon pullrequest-open)"
  local openIcon="$output"
  bats_run_zsh "$(icon check-success)"
  local successIcon="$output"
  bats_run_zsh "$(icon pullrequest-merged)"
  local mergedIcon="$output"

  bats_run_zsh "$PLAIN_LIST"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == "#27  ${openIcon}  ${successIcon}  Add login   2 days ago  tim" ]]
  [[ "${lines[1]}" == "#28  ${mergedIcon}     Fix logout  2 days ago  bot" ]]
}

@test "colors the id in the pull request id color" {
  bats_run_zsh "git-pullrequest-list"
  [[ "${lines[0]}" == *$'\e[38;5;105m#27'* ]]
}

@test "colors the date in the date color" {
  bats_run_zsh "git-pullrequest-list"
  [[ "${lines[0]}" == *$'\e[38;5;166m2 days ago'* ]]
}

@test "wraps the title in a hyperlink to the url" {
  bats_run_zsh "git-pullrequest-list"
  [[ "${lines[0]}" == *$'\e]8;;https://x.io/27\e\\'*"Add login"*$'\e]8;;\e\\'* ]]
  [[ "${lines[1]}" == *$'\e]8;;https://x.io/28\e\\'*"Fix logout"*$'\e]8;;\e\\'* ]]
}

@test "shows a different icon for open, draft, merged and closed" {
  git-pullrequest-list-raw() {
    echo "1▮a▮open▮2026-01-02▮tim▮u▮▮h▮b▮"
    echo "2▮b▮draft▮2026-01-02▮tim▮u▮▮h▮b▮"
    echo "3▮c▮merged▮2026-01-02▮tim▮u▮▮h▮b▮"
    echo "4▮d▮closed▮2026-01-02▮tim▮u▮▮h▮b▮"
  }
  bats_mock git-pullrequest-list-raw

  for state in open draft merged closed; do
    bats_run_zsh "$(icon pullrequest-$state)"
    local glyph="$output"
    bats_run_zsh "$PLAIN_LIST"
    [[ "$output" == *"#"[0-9]*"  ${glyph}"* ]]
  done
}

@test "colors the state icon by state" {
  bats_run_zsh "git-pullrequest-list"
  [[ "${lines[0]}" == *$'\e[38;5;35m'* ]]
  [[ "${lines[1]}" == *$'\e[38;5;65m'* ]]
}

@test "shows a relative date instead of the iso date" {
  bats_run_zsh "$PLAIN_LIST"
  [[ "$output" == *"2 days ago"* ]]
  [[ "$output" != *"2026-01-02"* ]]
}

@test "shows the renovate icon and name for app/renovate" {
  git-pullrequest-list-raw() {
    echo "9▮Bump deps▮open▮2026-01-02▮app/renovate▮https://x.io/9▮▮h▮b▮"
  }
  bats_mock git-pullrequest-list-raw

  bats_run_zsh "projects-load-definitions; printf '%s' \"\$PROJECTS[renovate:icon]\""
  local renovateIcon="$output"

  bats_run_zsh "$PLAIN_LIST"
  [[ "$output" == *"${renovateIcon}renovate"* ]]
  [[ "$output" != *"app/renovate"* ]]
}

@test "colors renovate with the project background color" {
  git-pullrequest-list-raw() {
    echo "9▮Bump deps▮open▮2026-01-02▮app/renovate▮https://x.io/9▮▮h▮b▮"
  }
  bats_mock git-pullrequest-list-raw

  bats_run_zsh "projects-load-definitions; printf '%s' \"\$PROJECTS[renovate:background:ansi]\""
  local ansi="$output"

  bats_run_zsh "git-pullrequest-list"
  [[ "$output" == *$'\e[38;5;'"${ansi}m"*"renovate"* ]]
}

@test "shows other authors unchanged" {
  bats_run_zsh "$PLAIN_LIST"
  [[ "${lines[0]}" == *"  tim"* ]]
  [[ "${lines[1]}" == *"  bot" ]]
}

@test "shows a check icon for success, failure and pending, and nothing without check" {
  git-pullrequest-list-raw() {
    echo "1▮a▮open▮2026-01-02▮tim▮u▮▮h▮b▮success"
    echo "2▮b▮open▮2026-01-02▮tim▮u▮▮h▮b▮failure"
    echo "3▮c▮open▮2026-01-02▮tim▮u▮▮h▮b▮pending"
    echo "4▮d▮open▮2026-01-02▮tim▮u▮▮h▮b▮"
  }
  bats_mock git-pullrequest-list-raw

  bats_run_zsh "$(icon check-success)"
  local success="$output"
  bats_run_zsh "$(icon check-failure)"
  local failure="$output"
  bats_run_zsh "$(icon check-pending)"
  local pending="$output"

  bats_run_zsh "$PLAIN_LIST"
  [[ "${lines[0]}" == "#1  "*"  ${success}  "* ]]
  [[ "${lines[1]}" == "#2  "*"  ${failure}  "* ]]
  [[ "${lines[2]}" == "#3  "*"  ${pending}  "* ]]
  [[ "${lines[3]}" != *"${success}"* && "${lines[3]}" != *"${failure}"* && "${lines[3]}" != *"${pending}"* ]]
}

@test "shows no url, labels, branches or state text" {
  bats_run_zsh "$PLAIN_LIST"
  [[ "$output" != *"https://x.io"* ]]
  [[ "$output" != *"bug"* ]]
  [[ "$output" != *"feat"* ]]
  [[ "$output" != *"main"* ]]
  [[ "$output" != *"open"* ]]
  [[ "$output" != *"merged"* ]]
}

@test "writes pull request count to OROSHI_FOLDER_STATE/github/<project>/pullrequests" {
  bats_run_zsh "git-pullrequest-list"
  [[ "$status" -eq 0 ]]
  [[ -f "$BATS_TMP_DIR/github/pixelastic/my-repo/pullrequests" ]]
  [[ "$(cat "$BATS_TMP_DIR/github/pixelastic/my-repo/pullrequests")" == "5" ]]
}

@test "creates parent directory if missing" {
  bats_run_zsh "git-pullrequest-list"
  [[ "$status" -eq 0 ]]
  [[ -d "$BATS_TMP_DIR/github/pixelastic/my-repo" ]]
}

@test "leaves the cache alone with --repo" {
  bats_run_zsh "git-pullrequest-list --repo pixelastic/imoen"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/github" ]]
}

@test "stops outside a GitHub repo without --repo" {
  git-directory-is-github() { return 1; }
  bats_mock git-directory-is-github

  bats_run_zsh "git-pullrequest-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
  [[ ! -e "$BATS_TMP_DIR/raw-args" ]]
}

@test "lists another repo outside a GitHub repo with --repo" {
  git-directory-is-github() { return 1; }
  bats_mock git-directory-is-github

  bats_run_zsh "git-pullrequest-list --repo pixelastic/imoen"
  [[ "$status" -eq 0 ]]
  [[ "${#lines[@]}" -eq 2 ]]
}

@test "prints nothing and exits non-zero without pull requests" {
  git-pullrequest-list-raw() {
    echo ""
  }
  bats_mock git-pullrequest-list-raw

  bats_run_zsh "git-pullrequest-list"
  [[ "$status" -ne 0 ]]
  [[ "$output" == "" ]]
}
