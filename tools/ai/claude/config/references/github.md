# Git GitHub helpers

Use these helpers instead of `gh` or raw `curl` calls on the GitHub API.

- `git-ci-open`: Open the CI web UI of the current branch
- `git-ci-type`: Returns the type of CI used (either circleci or actions)
- `git-ci-url`: Returns the base url of the CI web UI
- `git-comment-create`: Post a comment on an issue or a pull request, and print
  it as JSON
- `git-comment-delete`: Delete an issue or pull request comment, and print its
  ID as JSON
- `git-comment-edit`: Replace the body of an issue or pull request comment, and
  print it as JSON
- `git-comment-read`: Read one issue or pull request comment from its ID, and
  print it as JSON
- `git-github-api`: Call the GitHub API on a namespace and endpoint for the
  current repo (GET only)
- `git-github-branch-default`: Get the default branch name from the GitHub
  repository
- `git-github-branch-default-update`: Update the default branch for a GitHub
  repository
- `git-github-open`: Opens the current repo page on GitHub
- `git-github-open-settings`: Opens the current repo setting page on GitHub
- `git-github-org-has-access`: Checks if the current GitHub token can access an
  organization
- `git-github-project`: Returns owner/name from the GitHub remote URL
- `git-github-project-name`: Returns the repo name part from the GitHub remote
  URL
- `git-github-project-owner`: Returns the owner part from the GitHub remote URL
- `git-github-rate-limit`: Display current GitHub rate limit
- `git-github-repo-archive`: Archives the specified repo
- `git-github-repo-description`: Gets the description of the specified repo
- `git-github-repo-description-set`: Sets the description of the specified repo
- `git-github-repo-exists`: Checks if the specified repo exists
- `git-github-repo-is-archived`: Checks if the specified repo is archived
- `git-issue-close`: Close an issue, and print its id and state as JSON
- `git-issue-count`: Count how many open issues the current repo has
- `git-issue-create`: Create a new GitHub issue
- `git-issue-list`: List the issues of a repo as a colored table, one row per
  issue
- `git-issue-list-raw`: List the issues of a repo, one per line, for machine
  consumption
- `git-issue-open`: Open an issue in the browser, or the list of issues when no
  id is given
- `git-issue-read`: Read one issue with its full body and every comment, and
  print it as JSON
- `git-issue-reopen`: Reopen a closed issue, and print its id and state as JSON
- `git-issue-search`: Search the issues of a repo and print them as a JSON array
- `git-issue-update`: Update the title or the body of an issue, and print it as
  JSON
- `git-label-attach`: Attach a label to an issue or a pull request, and print
  them as JSON
- `git-label-create`: Create a label, and print it as JSON
- `git-label-delete`: Delete a label, and print its name as JSON
- `git-label-detach`: Detach a label from an issue or a pull request, and print
  them as JSON
- `git-label-list`: List the labels of a repo as a colored table, one row per
  label
- `git-label-list-raw`: List the labels of a repo, one per line, for machine
  consumption
- `git-label-update`: Rename a label or change its color or description, and
  print it as JSON
- `git-pullrequest-accept`: Merge a pull request, and print its id and the state
  obtained as JSON
- `git-pullrequest-close`: Close a pull request without merging it, and print
  its id and state as JSON
- `git-pullrequest-count`: Count how many open PRs the current repo has
- `git-pullrequest-list`: List the pull requests of a repo as a colored table,
  one row per pull request
- `git-pullrequest-list-raw`: List the pull requests of a repo, one per line,
  for machine consumption
- `git-pullrequest-open`: Open PRs in the browser
- `git-pullrequest-read`: Read one pull request with its full body, comments,
  files, commits and checks, and print it as JSON
- `git-pullrequest-reopen`: Reopen a closed pull request, and print its id and
  state as JSON
- `git-pullrequest-search`: Search the pull requests of a repo and print them as
  a JSON array
- `git-pullrequest-update`: Update the title or the body of a pull request, and
  print it as JSON

If unsure about flags, run `<helper> --help`.
