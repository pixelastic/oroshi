bats_load_library 'helper'

setup() {
	bats_tmp_dir

	# Mock external commands
	git-github-repo-exists() { return 1; }
	git-commit-create-all() {
		git -C "$PWD" add --all
		git -C "$PWD" commit --quiet --message "$1"
	}
	git-remote-create() { git -C "$PWD" remote add "$1" "$2"; }
	git-branch-push() { :; }
	gh() { :; }
	bats_mock git-github-repo-exists git-commit-create-all git-remote-create git-branch-push gh
}

@test "fails when no repo name given" {
	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"must pass the name"* ]]
}

@test "fails when directory already exists" {
	mkdir -p "$BATS_TMP_DIR/my-repo"

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create my-repo"
	[[ "$status" -ne 0 ]]
	[[ "$output" == *"already exists"* ]]
}

@test "creates local git repo with -n flag" {
	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create -n my-repo"
	[[ "$status" -eq 0 ]]
	[[ -d "$BATS_TMP_DIR/my-repo/.git" ]]
	[[ -f "$BATS_TMP_DIR/my-repo/.gitignore" ]]
	[[ -f "$BATS_TMP_DIR/my-repo/README.md" ]]
}

@test "fails and creates no directory when -a is set and org access is denied" {
	git-github-org-has-access() { return 1; }
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create -a my-repo"
	[[ "$status" -ne 0 ]]
	[[ ! -d "$BATS_TMP_DIR/my-repo" ]]
}

@test "prints the helper message when org access is denied" {
	git-github-org-has-access() {
		echo "SSO required: https://github.com/orgs/algolia/sso"
		return 1
	}
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create -a my-repo"
	[[ "$output" == *"https://github.com/orgs/algolia/sso"* ]]
}

@test "calls the access helper with algolia when -a is set" {
	git-github-org-has-access() { echo "$@" >>"$BATS_TMP_DIR/calls"; }
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create -a my-repo"
	[[ "$(cat "$BATS_TMP_DIR/calls")" == "algolia" ]]
}

@test "does not call the access helper without -a" {
	git-github-org-has-access() { echo "$@" >>"$BATS_TMP_DIR/calls"; }
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create my-repo"
	[[ ! -f "$BATS_TMP_DIR/calls" ]]
}

@test "does not call the access helper with -a and -n" {
	git-github-org-has-access() { echo "$@" >>"$BATS_TMP_DIR/calls"; }
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create -a -n my-repo"
	[[ ! -f "$BATS_TMP_DIR/calls" ]]
}

@test "calls the access helper with algolia when --algolia is set" {
	git-github-org-has-access() { echo "$@" >>"$BATS_TMP_DIR/calls"; }
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create --algolia my-repo"
	[[ "$(cat "$BATS_TMP_DIR/calls")" == "algolia" ]]
}

@test "creates only the local repo with --local" {
	gh() { echo "$@" >>"$BATS_TMP_DIR/gh-calls"; }
	bats_mock gh

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create --local my-repo"
	[[ "$status" -eq 0 ]]
	[[ -d "$BATS_TMP_DIR/my-repo/.git" ]]
	[[ ! -f "$BATS_TMP_DIR/gh-calls" ]]
}

@test "does not call the access helper with --algolia and --local" {
	git-github-org-has-access() { echo "$@" >>"$BATS_TMP_DIR/calls"; }
	bats_mock git-github-org-has-access

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create --algolia --local my-repo"
	[[ ! -f "$BATS_TMP_DIR/calls" ]]
}

@test "creates the remote as private with --private" {
	gh() { echo "$@" >>"$BATS_TMP_DIR/gh-calls"; }
	bats_mock gh

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create --private my-repo"
	[[ "$(cat "$BATS_TMP_DIR/gh-calls")" == "repo create --private pixelastic/my-repo" ]]
}

@test "creates the remote as public without --private" {
	gh() { echo "$@" >>"$BATS_TMP_DIR/gh-calls"; }
	bats_mock gh

	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create my-repo"
	[[ "$(cat "$BATS_TMP_DIR/gh-calls")" == "repo create --public pixelastic/my-repo" ]]
}

@test "README contains repo name" {
	bats_run_zsh "cd $BATS_TMP_DIR && git-directory-create -n my-repo"
	[[ "$(cat "$BATS_TMP_DIR/my-repo/README.md")" == "# my-repo" ]]
}
