# zsh-lint disable-file=missingHelpHandler
# This file is made globally available as ~/.zshenv.
# It contains all config available in all shells, in all directories.
# It loads specific oroshi-worktree config if needed

# Temporary directory
export TMPDIR="${TMPDIR:-/tmp}"

# Export HOST to the environment. Some tools (like Kitty) will read it.
export HOST

# Sidequests: plans & worktrees
export OROSHI_FOLDER_PLANS="${MOCK_OROSHI_FOLDER_PLANS:-$HOME/local/plans}"
export OROSHI_FOLDER_WORKTREES="${MOCK_OROSHI_FOLDER_WORKTREES:-$HOME/local/worktrees}"
export OROSHI_WORKTREE_ARCHIVES_DIR="$OROSHI_FOLDER_WORKTREES/_ARCHIVES"

# Temporary scripts and folders
export OROSHI_FOLDER_SCRATCH="${MOCK_OROSHI_FOLDER_SCRATCH:-$HOME/local/scratch}"
export OROSHI_FOLDER_TMP="${MOCK_OROSHI_FOLDER_TMP:-$HOME/local/tmp}"

# Code: projects and clones
export OROSHI_FOLDER_DEV="${MOCK_OROSHI_FOLDER_DEV:-$HOME/local/dev}"
export OROSHI_FOLDER_CLONE="${MOCK_OROSHI_FOLDER_CLONE:-$HOME/local/clone}"

# Data: persistent state and temporary cache
export OROSHI_FOLDER_STATE="${MOCK_OROSHI_FOLDER_STATE:-$HOME/local/state}"
export OROSHI_FOLDER_CACHE="${MOCK_OROSHI_FOLDER_CACHE:-$TMPDIR/oroshi}"

# Sensitive data, out of reach of sandboxes
export OROSHI_FOLDER_VAULT="${MOCK_OROSHI_FOLDER_VAULT:-$HOME/local/vault}"

# Main oroshi folder
export OROSHI_ROOT_MAIN="${OROSHI_ROOT_MAIN:-$HOME/.oroshi}"

# Skip detection if worktree-aware is disabled — OROSHI_ROOT and PATH/fpath
# are inherited from the parent process as-is
if [[ "$OROSHI_DISABLE_WORKTREE_AWARE" != "1" ]]; then
  # Where is the oroshi repo currently used?
  export OROSHI_ROOT=$OROSHI_ROOT_MAIN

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
