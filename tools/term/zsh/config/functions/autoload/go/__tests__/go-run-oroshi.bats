bats_load_library 'helper'

# The tests build in the shared scripts/src folder, so the tests of this file run in order
export BATS_NO_PARALLELIZE_WITHIN_FILE=true

setup() {
  bats_tmp_dir
  bats_disable_worktree_aware

  # Create a temporary mock command in the real scripts/src dir
  local srcDir="$OROSHI_ROOT/scripts/src/bats-test-build-pwd"
  mkdir -p "$srcDir/dist"

  # Build script records its pwd instead of calling go build
  cat > "$srcDir/build" <<'SCRIPT'
#!/usr/bin/env zsh
set -e
local binaryName="bats-test-build-pwd"
local srcDirectory="${OROSHI_ROOT}/scripts/src/${binaryName}"
pwd > "$srcDirectory/dist/recorded-pwd"
printf '#!/bin/sh\necho bats-ok "$@"' > "$srcDirectory/dist/$binaryName"
chmod +x "$srcDirectory/dist/$binaryName"
SCRIPT
  chmod +x "$srcDir/build"
  touch "$srcDir/main.go"

  # Non-Go directory to run from
  mkdir -p "$BATS_TMP_DIR/non-go-project"
  git -C "$BATS_TMP_DIR/non-go-project" init --initial-branch=main --quiet
}

teardown() {
  rm -rf "$OROSHI_ROOT/scripts/src/bats-test-build-pwd"
  rm -rf "$OROSHI_ROOT/scripts/src/bats-test-domain"
  bats_cleanup
}

@test "build runs from OROSHI_ROOT when PWD is outside the Go module" {
  bats_run_zsh "cd '$BATS_TMP_DIR/non-go-project' && go-run-oroshi bats-test-build-pwd"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"bats-ok"* ]]

  local recordedPwd
  recordedPwd="$(cat "$OROSHI_ROOT/scripts/src/bats-test-build-pwd/dist/recorded-pwd")"
  [[ "$recordedPwd" == "$OROSHI_ROOT" ]]
}

@test "builds and runs a binary located in a domain subdirectory" {
  local domainDir="$OROSHI_ROOT/scripts/src/bats-test-domain"
  local srcDir="$domainDir/bats-test-nested"
  mkdir -p "$srcDir/dist"

  # Fake build script writes a binary that prints a marker instead of calling go build
  cat > "$srcDir/build" <<'SCRIPT'
#!/usr/bin/env zsh
set -e
local binaryName="bats-test-nested"
local srcDirectory="${OROSHI_ROOT}/scripts/src/bats-test-domain/${binaryName}"
printf '#!/bin/sh\necho nested-ok' > "$srcDirectory/dist/$binaryName"
chmod +x "$srcDirectory/dist/$binaryName"
SCRIPT
  chmod +x "$srcDir/build"
  touch "$srcDir/main.go"

  bats_run_zsh "go-run-oroshi bats-test-nested"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"nested-ok"* ]]
}

# First argument is a help flag
@test "prints the documentation with --help as first argument" {
  bats_run_zsh "go-run-oroshi --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Build-if-needed and run a structured Go binary from scripts/src/"* ]]
  [[ "$output" == *"Usage:"* ]]
}

@test "prints the documentation with -h as first argument" {
  bats_run_zsh "go-run-oroshi -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "Build-if-needed and run a structured Go binary from scripts/src/"* ]]
  [[ "$output" == *"Usage:"* ]]
}

@test "does not build or run any binary when the first argument is a help flag" {
  bats_run_zsh "go-run-oroshi --help bats-test-build-pwd"
  [[ "$status" -eq 0 ]]
  [[ "$output" != *"bats-ok"* ]]
  [[ "$output" != *"Rebuilding"* ]]
  [[ ! -e "$OROSHI_ROOT/scripts/src/bats-test-build-pwd/dist/recorded-pwd" ]]
}

# Help flag comes later
@test "forwards --help to the binary when it is not the first argument" {
  bats_run_zsh "go-run-oroshi bats-test-build-pwd --help"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"bats-ok --help" ]]
}

@test "forwards -h to the binary when it is not the first argument" {
  bats_run_zsh "go-run-oroshi bats-test-build-pwd -h"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"bats-ok -h" ]]
}

# Shared code
@test "rebuilds when a .go file of the domain lib folder is newer than the binary" {
  local domainDir="$OROSHI_ROOT/scripts/src/bats-test-domain"
  local srcDir="$domainDir/bats-test-nested"
  mkdir -p "$srcDir/dist" "$domainDir/lib"

  cat > "$srcDir/build" <<'SCRIPT'
#!/usr/bin/env zsh
set -e
local binaryName="bats-test-nested"
local srcDirectory="${OROSHI_ROOT}/scripts/src/bats-test-domain/${binaryName}"
printf '#!/bin/sh\necho nested-ok' > "$srcDirectory/dist/$binaryName"
chmod +x "$srcDirectory/dist/$binaryName"
SCRIPT
  chmod +x "$srcDir/build"
  touch "$srcDir/main.go"

  # Binary is up to date with its own sources
  bats_run_zsh "go-run-oroshi bats-test-nested"
  [[ "$status" -eq 0 ]]

  # Shared code changes after the binary was built
  sleep 1
  touch "$domainDir/lib/shared.go"

  bats_run_zsh "go-run-oroshi bats-test-nested"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Rebuilding bats-test-nested"* ]]
}

@test "rebuilds when the domain go.mod is newer than the binary" {
  local domainDir="$OROSHI_ROOT/scripts/src/bats-test-domain"
  local srcDir="$domainDir/bats-test-nested"
  mkdir -p "$srcDir/dist"

  cat > "$srcDir/build" <<'SCRIPT'
#!/usr/bin/env zsh
set -e
local binaryName="bats-test-nested"
local srcDirectory="${OROSHI_ROOT}/scripts/src/bats-test-domain/${binaryName}"
printf '#!/bin/sh\necho nested-ok' > "$srcDirectory/dist/$binaryName"
chmod +x "$srcDirectory/dist/$binaryName"
SCRIPT
  chmod +x "$srcDir/build"
  touch "$srcDir/main.go" "$domainDir/go.mod"

  bats_run_zsh "go-run-oroshi bats-test-nested"
  [[ "$status" -eq 0 ]]

  sleep 1
  touch "$domainDir/go.mod"

  bats_run_zsh "go-run-oroshi bats-test-nested"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Rebuilding bats-test-nested"* ]]
}
