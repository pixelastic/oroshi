# zsh-lint disable-file=missingHelpHandler
# This file is globally available as ~/.zshenv, even in oroshi worktrees.
# So its responsibility is to guess if OROSHI_ROOT should be the main oroshi
# repo, or one of its worktrees, and then load all other config from there.

# Where do throw-away temp files go? Agents write to $TMPDIR/..., so it must
# never be empty (it would resolve to the filesystem root).
export TMPDIR="${TMPDIR:-/tmp}"

# Where are all plans located?
export OROSHI_FOLDER_PLANS="${MOCK_OROSHI_FOLDER_PLANS:-$HOME/local/plans}"
mkdir --parents "$OROSHI_FOLDER_PLANS"

# Where are all worktrees located?
export OROSHI_FOLDER_WORKTREES="${MOCK_OROSHI_FOLDER_WORKTREES:-$HOME/local/worktrees}"
export OROSHI_WORKTREE_ARCHIVES_DIR="$OROSHI_FOLDER_WORKTREES/_ARCHIVES"
mkdir --parents "$OROSHI_WORKTREE_ARCHIVES_DIR"

# Where are all throw-away agent scripts located?
export OROSHI_FOLDER_SCRATCH="${MOCK_OROSHI_FOLDER_SCRATCH:-$HOME/local/scratch}"
mkdir --parents "$OROSHI_FOLDER_SCRATCH"

# Where is the main oroshi checkout?
export OROSHI_ROOT_MAIN="${OROSHI_ROOT_MAIN:-$HOME/.oroshi}"

# Skip detection if worktree-aware is disabled — OROSHI_ROOT and PATH/fpath
# are inherited from the parent process as-is
if [[ "$OROSHI_DISABLE_WORKTREE_AWARE" != "1" ]]; then
  # Where is the oroshi repo currently used?
  export OROSHI_ROOT="$HOME/.oroshi"

  # Switch to the worktree if we're in an oroshi worktree
  if [[ "$PWD" == "$OROSHI_FOLDER_WORKTREES/oroshi--"* ]]; then
    # If in a submodule, we get the superproject, otherwise we get the toplevel
    local superproject="$(git rev-parse --show-superproject-working-tree)"
    if [[ "$superproject" != "" ]]; then
      export OROSHI_ROOT="$superproject"
    else
      export OROSHI_ROOT="$(git rev-parse --show-toplevel)"
    fi
  fi
fi

# Source other config from that root
source $OROSHI_ROOT/tools/term/zsh/config/zshenv-guest.zsh
