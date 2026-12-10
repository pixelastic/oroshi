bats_load_library 'helper'

setup() {
  bats_tmp_dir
  # Stub everything around the guard, and the list of stored secrets
  secret-exists() { grep --quiet --line-regexp "$1" "$BATS_TMP_DIR/stored-secrets"; }
  git-directory-is-github() { return 0; }
  colors-load-definitions() { typeset -Ag COLORS=([error]=red); }
  icons-load-definitions() {
    typeset -Ag ICONS=([git-issue]=I [git-pullrequest-default]=P)
  }
  git-github-project() { echo "pixelastic/testrepo"; }
  is-older() { return 1; }
  git-issue-count() { echo 3; }
  git-pullrequest-count() { echo 4; }
  bats_mock secret-exists git-directory-is-github colors-load-definitions icons-load-definitions git-github-project is-older git-issue-count git-pullrequest-count
  bats_mock_env BATS_TMP_DIR "$BATS_TMP_DIR"
  bats_mock_env OROSHI_FOLDER_STATE "$BATS_TMP_DIR/state"
}

populate() {
  local part="$1"
  local script="$BATS_TMP_DIR/populate.zsh"
  cat >"$script" <<ZSCRIPT
		source \$OROSHI_ROOT/tools/term/zsh/config/prompt/git/${part}.zsh
		GIT_DIRECTORY_IS_REPOSITORY=1
		GIT_DIRECTORY_IS_WORKTREE=0
		declare -Ag OROSHI_PROMPT_PARTS
		oroshi-prompt-populate:${part}
		echo "\${OROSHI_PROMPT_PARTS[${part}]}"
ZSCRIPT
  bats_run_zsh "source $script"
}

@test "git_issues_github shows the error color when the token is not stored" {
  : >"$BATS_TMP_DIR/stored-secrets"

  populate git_issues_github
  [[ "$status" -eq 0 ]]
  [[ "$output" == "%F{red}I%f" ]]
}

@test "git_issues_github counts the issues when the token is stored" {
  echo "GITHUB_TOKEN" >"$BATS_TMP_DIR/stored-secrets"
  mkdir --parents "$BATS_TMP_DIR/state/github/pixelastic/testrepo"
  echo 3 >"$BATS_TMP_DIR/state/github/pixelastic/testrepo/issues"

  populate git_issues_github
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"I3"* ]]
}

@test "git_pullrequests shows the error color when the token is not stored" {
  : >"$BATS_TMP_DIR/stored-secrets"

  populate git_pullrequests
  [[ "$status" -eq 0 ]]
  [[ "$output" == "%F{red}P %f" ]]
}

@test "git_pullrequests counts the pull requests when the token is stored" {
  echo "GITHUB_TOKEN" >"$BATS_TMP_DIR/stored-secrets"
  mkdir --parents "$BATS_TMP_DIR/state/github/pixelastic/testrepo"
  echo 4 >"$BATS_TMP_DIR/state/github/pixelastic/testrepo/pullrequests"

  populate git_pullrequests
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"P 4"* ]]
}
