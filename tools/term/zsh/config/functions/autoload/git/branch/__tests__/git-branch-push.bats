bats_load_library 'helper'

setup() {
	bats_git_dir 'my-repo'

	# Create a bare remote to push to
	BARE_REMOTE="$BATS_TMP_DIR/bare-remote.git"
	git init --bare "$BARE_REMOTE" --quiet
	bats_git remote add origin "$BARE_REMOTE"
}

@test "pushes current branch of target repo when called with --repo /path" {
	bats_run_zsh "git-branch-push --repo $BATS_GIT_DIR"
	[[ "$status" -eq 0 ]]

	# Verify the branch was pushed to the bare remote
	local remoteBranch="$(git -C "$BARE_REMOTE" branch --list main)"
	[[ "$remoteBranch" == *"main"* ]]
}

# Adds a submodule "sub" with its own bare remote, then pushes the parent.
# Submodule starts on main, identical to its upstream.
add_submodule() {
	SUB_REMOTE="$BATS_TMP_DIR/sub-remote.git"
	SUB_DIR="$BATS_GIT_DIR/sub"

	local seedDir="$BATS_TMP_DIR/sub-seed"
	git init --bare --initial-branch=main --quiet "$SUB_REMOTE"
	git init --initial-branch=main --quiet "$seedDir"
	git -C "$seedDir" config user.email "bats@oroshi"
	git -C "$seedDir" config user.name "Bats"
	git -C "$seedDir" commit --allow-empty --quiet --message="init"
	git -C "$seedDir" push --quiet "$SUB_REMOTE" main

	git -C "$BATS_GIT_DIR" \
		-c protocol.file.allow=always \
		submodule add --quiet "$SUB_REMOTE" sub
	git -C "$SUB_DIR" config user.email "bats@oroshi"
	git -C "$SUB_DIR" config user.name "Bats"
	bats_git commit --quiet --message="add sub"
	bats_git push --quiet --set-upstream origin main
}

sub_commit() {
	git -C "$SUB_DIR" commit --allow-empty --quiet --message="$1"
}

# Pushes a commit to the submodule remote from another clone
remote_commit() {
	local otherDir="$BATS_TMP_DIR/sub-other"
	git clone --quiet "$SUB_REMOTE" "$otherDir"
	git -C "$otherDir" config user.email "bats@oroshi"
	git -C "$otherDir" config user.name "Bats"
	git -C "$otherDir" commit --allow-empty --quiet --message="remote"
	git -C "$otherDir" push --quiet origin main
	git -C "$SUB_DIR" fetch --quiet
}

# Records every git call so tests can inspect the pushes
mock_git_calls() {
	git() {
		echo "$*" >>"$BATS_TMP_DIR/git-calls.txt"
		command git "$@"
	}
	bats_mock git
	bats_disable_worktree_aware
}

@test "pushes a clean ahead submodule with --include-submodules" {
	add_submodule
	sub_commit "ahead"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$(git -C "$SUB_REMOTE" rev-parse main)" == "$(git -C "$SUB_DIR" rev-parse main)" ]]
}

@test "pushes the parent after the submodule" {
	add_submodule
	sub_commit "ahead"
	bats_git commit --quiet --all --message="bump sub"
	mock_git_calls

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	local pushCalls="$(grep push "$BATS_TMP_DIR/git-calls.txt")"
	local subLine="$(grep --line-number -- "-C .*/sub push" <<<"$pushCalls" | head --lines=1 | cut --delimiter=: --fields=1)"
	local parentLine="$(grep --line-number -- "^push" <<<"$pushCalls" | head --lines=1 | cut --delimiter=: --fields=1)"
	[[ "$subLine" -lt "$parentLine" ]]
	[[ "$(git -C "$BATS_TMP_DIR/bare-remote.git" rev-parse main)" == "$(bats_git rev-parse main)" ]]
}

@test "prints one line per pushed submodule" {
	add_submodule
	sub_commit "ahead"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	local pushedLines="$(grep --count "^pushed sub$" <<<"$output")"
	[[ "$pushedLines" -eq 1 ]]
}

@test "skips a dirty submodule with a notice" {
	add_submodule
	sub_commit "ahead"
	echo "dirt" >"$SUB_DIR/dirty.txt"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$output" == *"skipped sub (dirty)"* ]]
	[[ "$(git -C "$SUB_REMOTE" rev-parse main)" != "$(git -C "$SUB_DIR" rev-parse main)" ]]
}

@test "skips a detached submodule with a notice" {
	add_submodule
	git -C "$SUB_DIR" checkout --quiet --detach

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$output" == *"skipped sub (detached)"* ]]
	[[ "$output" != *"pushed sub"* ]]
}

@test "skips a never-pushed submodule with a notice" {
	add_submodule
	git -C "$SUB_DIR" checkout --quiet -b feature

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$output" == *"skipped sub (never pushed)"* ]]
	[[ "$(git -C "$SUB_REMOTE" branch --list feature)" == "" ]]
}

@test "skips a behind submodule with a notice" {
	add_submodule
	remote_commit

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$output" == *"skipped sub (behind)"* ]]
}

@test "skips a diverged submodule with a notice" {
	add_submodule
	remote_commit
	sub_commit "local"
	local remoteHead="$(git -C "$SUB_REMOTE" rev-parse main)"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$output" == *"skipped sub (diverged)"* ]]
	[[ "$(git -C "$SUB_REMOTE" rev-parse main)" == "$remoteHead" ]]
}

@test "skips an identical submodule silently" {
	add_submodule

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$output" != *"sub"* ]]
}

@test "aborts before the parent push when a submodule push fails" {
	add_submodule
	sub_commit "ahead"
	bats_git commit --quiet --all --message="bump sub"
	# Remote disappears, the submodule push cannot succeed
	rm --recursive --force "$SUB_REMOTE"
	local parentRemoteHead="$(git -C "$BATS_TMP_DIR/bare-remote.git" rev-parse main)"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules"
	[[ "$status" -ne 0 ]]

	[[ "$(git -C "$BATS_TMP_DIR/bare-remote.git" rev-parse main)" == "$parentRemoteHead" ]]
}

@test "does not forward --force to the submodule" {
	add_submodule
	sub_commit "ahead"
	mock_git_calls

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules --force"
	[[ "$status" -eq 0 ]]

	local subPush="$(grep -- "-C .*/sub push" "$BATS_TMP_DIR/git-calls.txt")"
	[[ "$subPush" != "" ]]
	[[ "$subPush" != *"--force"* ]]
	local parentPush="$(grep -- "^push" "$BATS_TMP_DIR/git-calls.txt")"
	[[ "$parentPush" == *"--force"* ]]
}

@test "forwards --no-verify to the submodule" {
	add_submodule
	sub_commit "ahead"
	mock_git_calls

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules --no-verify"
	[[ "$status" -eq 0 ]]

	local subPush="$(grep -- "-C .*/sub push" "$BATS_TMP_DIR/git-calls.txt")"
	[[ "$subPush" == *"--no-verify"* ]]
}

@test "forwards --dry-run to the submodule" {
	add_submodule
	sub_commit "ahead"
	local remoteHead="$(git -C "$SUB_REMOTE" rev-parse main)"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push --include-submodules --dry-run"
	[[ "$status" -eq 0 ]]

	[[ "$(git -C "$SUB_REMOTE" rev-parse main)" == "$remoteHead" ]]
}

@test "leaves submodules untouched without the flag" {
	add_submodule
	sub_commit "ahead"
	local remoteHead="$(git -C "$SUB_REMOTE" rev-parse main)"

	bats_run_zsh "cd $BATS_GIT_DIR && git-branch-push"
	[[ "$status" -eq 0 ]]

	[[ "$(git -C "$SUB_REMOTE" rev-parse main)" == "$remoteHead" ]]
	[[ "$output" != *"pushed sub"* ]]
}

@test "pushes the submodules of the --repo target" {
	add_submodule
	sub_commit "ahead"

	bats_run_zsh "cd $BATS_TMP_DIR && git-branch-push --repo $BATS_GIT_DIR --include-submodules"
	[[ "$status" -eq 0 ]]

	[[ "$(git -C "$SUB_REMOTE" rev-parse main)" == "$(git -C "$SUB_DIR" rev-parse main)" ]]
}
