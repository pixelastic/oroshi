bats_load_library 'helper'

setup() {
	bats_tmp_dir

	# Mock every command that touches the network, node or the shell state.
	# git-directory-create only creates the target directory and logs its args.
	git-directory-create() {
		echo "$@" >>"$BATS_TMP_DIR/create-calls"
		for last; do :; done
		mkdir -p "$last"
	}
	nvm() { :; }
	yarn-init() { :; }
	yarn-dependency-add-dev() { :; }
	yarn() { echo "$@" >>"$BATS_TMP_DIR/yarn-calls"; }
	git-commit-create-all() { :; }
	git-branch-rebase() { :; }
	git-branch-push() { echo "push" >>"$BATS_TMP_DIR/push-calls"; }
	mark() { :; }
	bats_mock git-directory-create nvm yarn-init yarn-dependency-add-dev yarn \
		git-commit-create-all git-branch-rebase git-branch-push mark
	bats_disable_worktree_aware
}

@test "runs the aberlaas setup without extra flags by default" {
	bats_run_zsh "cd $BATS_TMP_DIR && OROSHI_NVM_LOADED=1 git-directory-create-all my-repo"
	[[ "$status" -eq 0 ]]
	grep --line-regexp --fixed-strings "run aberlaas setup" "$BATS_TMP_DIR/yarn-calls"
}

@test "-a adds --circleci=0 --renovate=0 to the aberlaas setup" {
	bats_run_zsh "cd $BATS_TMP_DIR && OROSHI_NVM_LOADED=1 git-directory-create-all -a my-repo"
	[[ "$status" -eq 0 ]]
	grep --line-regexp --fixed-strings "run aberlaas setup --circleci=0 --renovate=0" "$BATS_TMP_DIR/yarn-calls"
}

@test "--algolia adds --circleci=0 --renovate=0 to the aberlaas setup" {
	bats_run_zsh "cd $BATS_TMP_DIR && OROSHI_NVM_LOADED=1 git-directory-create-all --algolia my-repo"
	[[ "$status" -eq 0 ]]
	grep --line-regexp --fixed-strings "run aberlaas setup --circleci=0 --renovate=0" "$BATS_TMP_DIR/yarn-calls"
}

@test "--local skips the push and the aberlaas setup" {
	bats_run_zsh "cd $BATS_TMP_DIR && OROSHI_NVM_LOADED=1 git-directory-create-all --local my-repo"
	[[ "$status" -eq 0 ]]
	[[ ! -f "$BATS_TMP_DIR/push-calls" ]]
	[[ "$(cat "$BATS_TMP_DIR/yarn-calls")" != *"setup"* ]]
}

@test "passes the original long flags through to git-directory-create" {
	bats_run_zsh "cd $BATS_TMP_DIR && OROSHI_NVM_LOADED=1 git-directory-create-all --local --private my-repo"
	[[ "$status" -eq 0 ]]
	[[ "$(cat "$BATS_TMP_DIR/create-calls")" == "--local --private my-repo" ]]
}
