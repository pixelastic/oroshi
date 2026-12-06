# Process helpers

Use these helpers to find and manage processes.

- `process-cwd`: Get working directory for a PID from /proc
- `process-detach`: Completely detach a process from the current session
- `process-exists`: Check if a process with the given PID is alive
- `process-find`: Find PIDs by exact process name, one per line
- `process-kill`: Stop a process by its PID and wait until it is really closed
- `process-name`: Get executable name for a PID from /proc
- `process-parent`: Get parent PID for a process from /proc
- `process-tree`: Display process ancestry as a colored tree with └── connectors
- `process-tree-raw`: Walk ancestor chain as PID

If unsure about flags, run `<helper> --help`.
