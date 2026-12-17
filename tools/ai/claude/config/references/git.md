# Git helpers

Use these helpers instead of raw `git` commands and pipelines.

- `git-branch-color`: Return the color of a specific branch
- `git-branch-colorize`: Displays a colorized version of a branch name
- `git-branch-copy`: Copy a branch
- `git-branch-create`: Create a new local branch
- `git-branch-current`: Display name of current branch
- `git-branch-distance`: Count how many commits the branch is ahead/behind of
  another
- `git-branch-exists`: Check if the given branch exists
- `git-branch-exists-remote`: Checks if a given branch exists on a remote
- `git-branch-gone`: Check if the specified branch has its upstream gone
- `git-branch-last-subject`: Print the subject line of the last commit on a
  branch
- `git-branch-list`: Display the list of local branches
- `git-branch-list-raw`: Display a raw list of all local branches
- `git-branch-list-remote`: Display the list of remote branches
- `git-branch-list-remote-raw`: Display a raw list of all remote branches
- `git-branch-merge`: Merges current branch with specified one
- `git-branch-parent`: Return the closest parent branch of the current branch
- `git-branch-prune`: Prune all local branches whose upstream is gone
- `git-branch-pull`: Pull a branch
- `git-branch-pull-pretty`: Auto-build and run the git-branch-pull-pretty Go
  binary
- `git-branch-push`: Push a branch
- `git-branch-push-pretty`: Auto-build and run the git-branch-push-pretty Go
  binary
- `git-branch-push-status`: Check the status of the current branch against its
  remote counterpart.
- `git-branch-rebase`: Rebase current branch on top of specified branch
- `git-branch-rebase-interactive`: Rebase current branch up to specified commit,
  interactively
- `git-branch-remote`: Display remote of a given branch
- `git-branch-remote-distance`: Count how many commits the branch is
  ahead/behind of its remote counterpart
- `git-branch-remote-distance-raw`: Machine-readable ahead/behind count between
  a branch and its remote counterpart
- `git-branch-remove`: Delete local branches
- `git-branch-remove-remote`: Remove one or several branches from a remote
- `git-branch-rename`: Rename a git branch
- `git-branch-rename-master-to-main`: Rename master branch to main for a GitHub
  repository
- `git-branch-slug`: Return filesystem-safe slug: / → \_, . → -
- `git-branch-squash`: Squash all commits before the specified commit together
- `git-branch-switch`: Switch to the specified branch (or commit, or tag)
- `git-commit-cancel`: Cancel last commit, keeping changes staged
- `git-commit-closest`: Given two commit, display the one that is closer
- `git-commit-colorize`: Displays a colorized version of a commit hash
- `git-commit-count`: Count the number of commits between two commits
- `git-commit-create`: Commit staged changes
- `git-commit-create-all`: Stage all changes and commit
- `git-commit-create-all-auto`: Stage all, auto-generate commit message, and
  commit
- `git-commit-current`: Display the current commit hash
- `git-commit-dependency`: Ease committing updated dependency
- `git-commit-diff`: Display the full net diff of a range
- `git-commit-diffstat`: Display the files changed within a range, as a plain
  git diffstat
- `git-commit-diffstat-pretty`: Show a pretty diff stat between two commits
- `git-commit-edit`: Edit last commit
- `git-commit-exists`: Check if the given local commit exists
- `git-commit-has-file`: Check if a file exists in a commit
- `git-commit-has-files`: Check if all given files exist in a commit
- `git-commit-is-before`: Check if one commit is a strict ancestor of another
- `git-commit-list`: Display the commits of a range, as hash and subject
- `git-commit-list-pretty`: Display the list of commits, as a graph
- `git-commit-list-raw`: Machine-readable list of commits:
  shortHash▮relativeDate▮authorName▮subject
- `git-commit-message`: Node wrapper around bin/git-commit-message.js to ensure
  it runs in a Node environment
- `git-commit-remove`: Remove a local commit from history, like it never existed
- `git-commit-remove-all`: Remove local commits until the one specified
  (included)
- `git-commit-submodule`: Commit the content of a specific submodule with a
  chore() message
- `git-config-exists`: Check if a config key is defined
- `git-config-get`: Display a config value
- `git-config-remove`: Remove a config value
- `git-config-set`: Set a config value
- `git-date-colorize`: Displays a colorized version of a relative date
- `git-dependencies-in-progress-lockfile`: Return the semaphore lockfile path
  for dependency updates
- `git-dependencies-update`: Update project dependencies if changed since
  specified commit
- `git-dependencies-update-node`: Update node dependencies if they changed since
  the specified commit
- `git-dependencies-update-ruby`: Update ruby dependencies if they changed since
  the specified commit
- `git-directory-create`: Create a new repository locally, and on GitHub
- `git-directory-create-all`: Create a new repository locally, and on GitHub,
  and install all deps
- `git-directory-dirty-count`: Count dirty files (modified, staged, untracked)
  in a directory
- `git-directory-gitdir`: Returns the git directory (GIT_DIR) for the current
  repo or worktree
- `git-directory-has-staged-files`: Check if current directory has at least one
  file staged.
- `git-directory-has-submodules`: Boolean: does the current or given repo have
  submodules?
- `git-directory-is-dirty`: Check if a directory is dirty, ie. contains at least
  one modified, deleted or new file
- `git-directory-is-dot-git`: Check if currently in a .git folder
- `git-directory-is-github`: Check if the remote repository is hosted on GitHub
- `git-directory-is-repository`: Check if a directory is a git repository
- `git-directory-is-submodule`: Boolean: is the current (or given) path inside a
  git submodule?
- `git-directory-is-worktree`: Boolean: is the current (or given) path a linked
  git worktree?
- `git-directory-list`: List all files available for commit
- `git-directory-name`: Returns the best human-readable name for a git
  repository
- `git-directory-root`: Returns the path to the git root
- `git-directory-superproject`: Returns the root of the repo containing the
  current (or given) submodule
- `git-directory-sync`: Clone or pull a directory to its latest version
- `git-directory-url`: Returns the current repo url
- `git-distance-parse`: Parse a git upstream:track string into separate
  ahead▮behind counts
- `git-file-add`: Add files to the staging area
- `git-file-diff`: Display diff of modified files in current directory
- `git-file-edit`: Open all modified files in nvim
- `git-file-fix-conflicts`: Open in vim all files that have conflicts
- `git-file-forget`: Stop tracking file(s) but keep them in working directory
- `git-file-has-changed`: Check if file(s) changed, relative to commits
- `git-file-in-head`: Check if a file exists in the HEAD commit
- `git-file-is-staged`: Check if a file is staged for commit (appears under
  "Changes to be committed")
- `git-file-lint`: Lint all dirty ZSH, BATS, JS, Python, Go, Lua, JSON,
  Markdown, SVG, TOML, XML and YML files in the working tree, grouped by type
- `git-file-list-dirty`: List all dirty files (modified, added, or deleted since
  last commit) with colors
- `git-file-list-dirty-raw`: List all dirty files (modified, added, or deleted
  since last commit)
- `git-file-list-dirty-stageable`: List all stageable files (that can be added
  to the staging area)
- `git-file-list-dirty-stageable-raw`: List all stageable files (that can be
  added to the staging area)
- `git-file-list-staged`: List all staged files
- `git-file-list-staged-raw`: List all staged files
- `git-file-path`: Returns the relative path (from the git root) of a given file
- `git-file-resurrect`: Restore a deleted file from git history or working tree
- `git-file-revert`: Cancel all changes made to a file since last commit
- `git-file-test`: Run ZSH, Vitest, Go, Lua, and pytest tests for all dirty
  files that have an associated test
- `git-file-test-token-saving`: Run git-file-test with output reduced to
  failures only
- `git-file-unstage`: Remove the file from the staging area
- `git-file-unstage-all`: Remove all files from the staging area
- `git-file-watch`: Auto-build and run the git-file-watch Go binary
- `git-file-watch-review-end`: Remove processed review comments by ID
- `git-file-watch-review-start`: Output simplified JSON of review comments
  (without commitHash)
- `git-file-watch-worktree`: Watch the diff since the worktree was created
- `git-git-version`: Display the current git version
- `git-merge-json`: Three-way merge of JSON arrays of strings, keeping both
  sides
- `git-message-colorize`: Displays a colorized version of a commit message
- `git-object-type`: Displays the type of the object
- `git-rebase-in-progress`: Check if current repo is currently rebasing
- `git-rebase-info-raw`: Returns rebase state as ▮-separated fields
- `git-remote-branch`: Display the name of the branch on the remote, tracked by
  the specified branch
- `git-remote-color`: Return the string color of a specific remote
- `git-remote-colorize`: Displays a colorized version of a remote name
- `git-remote-create`: Create a new remote
- `git-remote-current`: Display name of current remote
- `git-remote-exists`: Check if a remote exists
- `git-remote-list`: Display the list of remotes
- `git-remote-list-raw`: Display the list of remotes in raw format, without
  columns not colors
- `git-remote-remove`: Remove one or more git remotes
- `git-remote-rename`: Rename a git remote
- `git-remote-switch`: Change the remote of the current branch
- `git-remote-url`: Gets the url of a given remote
- `git-stash-apply`: Apply stash and delete it
- `git-stash-create`: Stash current files with optional message
- `git-stash-exists`: Check if the current directory has at least one stash
- `git-stash-list`: Display the list of stashes
- `git-stash-list-raw`: Machine-readable list of stashes: index▮message▮date
- `git-status-raw`: Normalize git status --porcelain into filepath▮X▮Y format
- `git-submodule-branch`: Return the branch configured in .gitmodules for a
  submodule, or main
- `git-submodule-colorize`: Displays a colorized version of a submodule name
- `git-submodule-commit-all-auto`: Auto-commit all dirty submodules and their
  pointers in the parent
- `git-submodule-create`: Add a new submodule to a repo
- `git-submodule-list`: Display the list of submodules
- `git-submodule-list-raw`: Machine-readable list of submodules:
  name▮hash▮branch
- `git-submodule-oroshi-private-push`: Push the oroshi `private` submodule when
  it is ahead of its remote
- `git-submodule-range`: Give a range inside a submodule from a range in the
  parent repo: prints the ids recorded at the start and end refs
- `git-submodule-remove`: Remove submodules from a repo
- `git-submodule-update-all`: Update all submodules and checkout their
  configured branch
- `git-tag-colorize`: Displays a colorized version of a tag name
- `git-tag-commit`: Displays the commit the specified tag points to
- `git-tag-create`: Create a new local tag
- `git-tag-current`: Display name of current tag
- `git-tag-current-all`: Display all tags pointing to a specific commit
- `git-tag-exists`: Check if at tag exists
- `git-tag-list`: Display a list of all tags
- `git-tag-list-raw`: Display a raw list of all tags
- `git-tag-list-remote`: Get the list of all remote tags
- `git-tag-list-remote-raw`: Display a raw list of all remote tags
- `git-tag-pull`: Pull all tags
- `git-tag-push`: Push a tag
- `git-tag-remove`: Delete local tags
- `git-tag-remove-remote`: Delete remote tags
- `git-tag-status`: Displays the status of the specific tag, relative to the
  specified commit
- `git-tag-switch`: Switch to specific tag
- `git-worktree-archive`: Save worktree artifacts (plan dir + commit log) to
  archives before deletion
- `git-worktree-commits-record`: Append the commits of a worktree that are ahead
  of main to commits.json, in its plan directory
- `git-worktree-create`: Create a Worktree for a branch (new or existing) and cd
  into it
- `git-worktree-create-kitty`: Create a Worktree for a branch in a new focused
  Kitty tab
- `git-worktree-delete`: Remove one or more Worktree directories, branches, and
  archive artifacts
- `git-worktree-distance`: Ahead/behind commit count between current worktree
  branch and main
- `git-worktree-distance-raw`: Ahead/behind commit count between a branch and
  main, machine-readable
- `git-worktree-has-plan`: Boolean: does the current context have an associated
  plan in the external store?
- `git-worktree-is-ahead`: Returns 0 if the worktree branch has commits ahead of
  main, 1 otherwise
- `git-worktree-is-behind`: Returns 0 if the worktree branch is behind main, 1
  otherwise
- `git-worktree-is-oroshi`: Check if current (or given) repository is a worktree
  of oroshi
- `git-worktree-list`: List linked worktrees with branch, dirty count, distance
  vs main, date, and last commit message
- `git-worktree-list-raw`: List all linked worktrees:
  branch▮path▮dirtyCount▮ahead▮behind▮relativeDate▮message
- `git-worktree-main`: Print the absolute path of the Git Repo Main from
  anywhere
- `git-worktree-name`: Print the branch name of the current linked worktree
- `git-worktree-path`: Print the filesystem path of a Worktree given its branch
  name
- `git-worktree-pull`: Pull main into current worktree and sync dependencies
- `git-worktree-push`: Push current worktree into main and sync dependencies
- `git-worktree-rename`: Rename a linked worktree's branch, directory, and
  external plan dir
- `git-worktree-start`: Commit where this worktree's branch leaves main
  (merge-base with main)
- `git-worktree-submodule-pointer-differs`: Check if a submodule pointer differs
  between worktree and main
- `git-worktree-submodule-preflight`: Verify Git Repo Main's submodules are
  clean and synced with remote
- `git-worktree-switch`: cd into a Worktree by branch name, or into the Git Repo
  Main when given 'main'
- `git-worktree-switch-kitty`: Open a Worktree (or Git Repo Main) in a new
  focused Kitty tab
- `hunk`: Wrapper around hunkdiff binary

If unsure about flags, run `<helper> --help`.
