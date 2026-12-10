# Spinoffs

What runs in parallel of the main session, and how the hooks and the status line
tell its kinds apart.

## Language

**Spinoff**:

A unit of work that runs in parallel of the main session: a sub-agent, a worker,
a tangent, a background shell or a monitor.

_Avoid_: satellite, companion, side task, background task, parallel task

**Worker**:

A spinoff that does one task in its own Kitty tab, in the current directory, and
ends with a written result. The user can watch it.

_Avoid_: sub-agent, helper, delegate

**Sub-agent**:

A spinoff started with the `Agent` tool, which runs inside the session and
returns only its conclusion. The user cannot watch it.

_Avoid_: worker, helper, delegate

**Background shell**:

A Bash command started with `run_in_background`, which keeps running after the
tool call returns.

_Avoid_: background command, background job, async shell

**Monitor**:

A spinoff that streams the output lines of a command to the session as events.

_Avoid_: watcher, stream, listener

**Spinoff flag**:

The `[bg:<tool_use_id>]` or `[monitor:<tool_use_id>]` prefix that the PreToolUse
hook adds to the description of a background shell or a monitor.

_Avoid_: marker, tag, identifier, key

## Relationships

- A session has zero or more **spinoffs**, of five kinds.
- Only a **background shell** and a **monitor** carry a **spinoff flag**, since
  the Stop hook reports both with the type `shell`.
- The Stop hook lists the **spinoffs** still running. A finished **background
  shell** or **monitor** leaves the list at the next Stop.
