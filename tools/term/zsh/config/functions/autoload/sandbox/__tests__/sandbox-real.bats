bats_load_library 'helper'
bats_load_library 'sandbox-helper'

# What the sandbox must let Go do in a project, run with the real profile.
# The project is created outside the sandbox, only the go commands run inside.
setup() {
  sandbox_skip_if_sandboxed

  sandbox_project_dir 'go'
  local dir="$SANDBOX_PROJECT_DIR"

  cat >"$dir/go.mod" <<'EOF'
module nonotest

go 1.26.5
EOF
  cat >"$dir/add.go" <<'EOF'
package nonotest

func Add(a, b int) int { return a + b }
EOF
  cat >"$dir/add_test.go" <<'EOF'
package nonotest

import "testing"

func TestAdd(t *testing.T) {
	if Add(1, 2) != 3 {
		t.Fatal("1 + 2 should be 3")
	}
}
EOF
}

teardown() {
  sandbox_cleanup
}

@test "go build succeeds in a project the sandbox can only read" {
  bats_sandbox_run go build ./...

  [[ "$status" -eq 0 ]]
}

@test "go test succeeds in a project the sandbox can only read" {
  bats_sandbox_run go test ./...

  [[ "$status" -eq 0 ]]
}

@test "go vet succeeds in a project the sandbox can only read" {
  bats_sandbox_run go vet ./...

  [[ "$status" -eq 0 ]]
}

@test "the sandbox cannot write in a project it can only read" {
  bats_sandbox_run touch "$SANDBOX_PROJECT_DIR/forbidden"

  [[ "$status" -ne 0 ]]
  [[ ! -e "$SANDBOX_PROJECT_DIR/forbidden" ]]
}

@test "files written by the sandboxed command get 644, not group-writable" {
  local file="/tmp/oroshi/sandbox-umask-$BATS_SUITE_TEST_NUMBER-$$"
  mkdir --parents /tmp/oroshi

  bats_sandbox_run touch "$file"

  [[ "$status" -eq 0 ]]
  [[ "$(stat --format '%a' "$file")" == "644" ]]
  rm --force "$file"
}
