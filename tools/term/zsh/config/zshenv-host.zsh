# zsh-lint disable-file=missingHelpHandler
# This file is globally available as ~/.zshenv, even in oroshi worktrees.
# So its responsibility is to guess if OROSHI_ROOT should be the main oroshi
# repo, or one of its worktrees, and then load all other config from there.

# Where are all worktrees located? Defined here, not next to OROSHI_FOLDER_STATE
# in zshenv-guest.zsh, because the OROSHI_ROOT detection below needs it first.
export OROSHI_FOLDER_WORKTREES="${MOCK_OROSHI_FOLDER_WORKTREES:-$HOME/local/worktrees}"
export OROSHI_WORKTREE_ARCHIVES_DIR="$OROSHI_FOLDER_WORKTREES/_ARCHIVES"
mkdir --parents "$OROSHI_WORKTREE_ARCHIVES_DIR"

# Where are all plans located?
export OROSHI_FOLDER_PLANS="${MOCK_OROSHI_FOLDER_PLANS:-$HOME/local/plans}"
mkdir --parents "$OROSHI_FOLDER_PLANS"

# Where is the main oroshi checkout? Unlike OROSHI_ROOT, it never follows a
# worktree. A value already set is kept, so tests can mock it.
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
