# Returns the number of currently opened pullrequests
function oroshi-prompt-populate:git_pullrequests() {
  source help-check || return 0
  OROSHI_PROMPT_PARTS[git_pullrequests]=""
  (($GIT_DIRECTORY_IS_REPOSITORY)) || return
  git-directory-is-github || return

  colors-load-definitions
  icons-load-definitions

  # No stored GITHUB_TOKEN_READONLY
  if ! secret-list | grep --quiet --line-regexp GITHUB_TOKEN_READONLY; then
    OROSHI_PROMPT_PARTS[git_pullrequests]="%F{$COLORS[error]}$ICONS[git-pullrequest-default] %f"
    return
  fi

  local projectName="$(git-github-project)"
  local cacheFolderPath="${OROSHI_FOLDER_STATE}/github/${projectName}"
  mkdir --parents $cacheFolderPath

  local pullrequestsCacheFile="${cacheFolderPath}/pullrequests"
  local cacheDuration=1440 # In minutes

  # We update the count if file does not exist, or too old
  if [[ ! -r $pullrequestsCacheFile ]] || is-older $pullrequestsCacheFile $cacheDuration; then
    git-pullrequest-count >$pullrequestsCacheFile
  fi

  local pullrequestCount="$(<$pullrequestsCacheFile)"
  if [[ $pullrequestCount != "0" ]]; then
    local prStatus="%F{$COLORS[git-pullrequest]}$ICONS[git-pullrequest-default] ${pullrequestCount}%f"
    OROSHI_PROMPT_PARTS[git_pullrequests]="$prStatus"
  fi
}
