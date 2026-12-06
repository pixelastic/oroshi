# Go helpers

Use these helpers instead of raw `go` tooling commands.

- `go-fix`: Fix Go files by organizing imports and applying strict formatting
- `go-lint`: Lint one or more Go files or directories via golangci-lint
- `go-module-root`: Return the path to the nearest Go module root (directory
  containing go.mod)
- `go-run-oroshi`: Build-if-needed and run a structured Go binary from
  scripts/src/
- `go-test`: Run Go tests for the packages containing the given files or
  directories
- `go-test-path`: Resolve a Go file to its corresponding test file
- `go-test-token-saving`: Run go-test with output reduced to failures only
- `go-tool-path`: Return the path to a Go tool binary installed in oroshi

If unsure about flags, run `<helper> --help`.
