bats_load_library 'helper'
bats_load_library 'sandbox-helper'

setup() {
  # The nono profile pins the Go toolchain in executable_dirs (no glob support).
  # The test module declares that same version, so nono lets Go run its toolchain
  PINNED_GO_VERSION="1.26.5"

  sandbox_skip_if_sandboxed
  sandbox_project_dir 'go'

  # Tiny Go module: one function, its test, and a main that prints it
  cat >"$SANDBOX_PROJECT_DIR/go.mod" <<EOF
module sandboxtest

go $PINNED_GO_VERSION
EOF

  cat >"$SANDBOX_PROJECT_DIR/greet.go" <<'EOF'
package main

import "fmt"

// Greet returns a greeting for the given name
func Greet(name string) string {
	return "hello " + name
}

func main() {
	fmt.Println(Greet("sandbox"))
}
EOF

  cat >"$SANDBOX_PROJECT_DIR/greet_test.go" <<'EOF'
package main

import "testing"

func TestGreet(t *testing.T) {
	if got := Greet("bats"); got != "hello bats" {
		t.Fatalf("Greet() = %q", got)
	}
}
EOF
}

teardown() {
  sandbox_cleanup
}

@test "go version matches the toolchain pinned in the nono profile" {
  local goVersion="$(go env GOVERSION)"
  if [[ "$goVersion" != "go$PINNED_GO_VERSION" ]]; then
    echo "Go is now $goVersion, but the nono profile pins go$PINNED_GO_VERSION." >&2
    echo "Update executable_dirs in oroshi.json and PINNED_GO_VERSION in this file." >&2
    return 1
  fi
}

@test "go build succeeds" {
  # The binary is discarded: the project is read-only, so a main package cannot write it
  bats_sandbox_run go build -o /dev/null ./...
  [[ "$status" -eq 0 ]]
}

@test "go run prints the output of a main package" {
  bats_sandbox_run go run .
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"hello sandbox"* ]]
}

@test "go-test runs the project tests" {
  bats_sandbox_run zsh -c 'go-test greet.go'
  [[ "$status" -eq 0 ]]
}

# The first run compiles golangci-lint into the Go build cache
@test "go-lint lints a project file" {
  bats_sandbox_run zsh -c 'go-lint greet.go'
  [[ "$status" -eq 0 ]]
}

@test "writing a file in the read-only project fails" {
  bats_sandbox_run touch forbidden.txt
  [[ "$status" -ne 0 ]]
  [[ ! -e "$SANDBOX_PROJECT_DIR/forbidden.txt" ]]
}
