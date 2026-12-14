---
name: sidequest
description: Use when the user asks to start a sidequest. This will start a new worktree in a new kitty tab, to work on a specific part of the conversation.
---

# Sidequest

## Overview

Compact a specific part of the current conversation into a sidequest document.
This creates a new Worktree, Kitty tab, and Claude session, in one command.

Each tool call costs one model turn, and each turn re-reads the whole session.
Run exactly one command, and do not explore the repo.

---

## Core Workflow

### Step 1 — Run `sidequest`

**Goal:** Create the sidequest in one call.

**Exit criterion:** The command printed "Sidequest created in tab `<slug>`".

```zsh
sidequest <slug> [--project <name>] <<'SIDEQUEST_EOF'
- Problem: ...
- Objective: ...
- Files: ...
- Suggested skills: ...
SIDEQUEST_EOF
```

- **Slug:** derive a kebab-case slug of at most 2 words from the conversation.
- **Project:** pass the project name the user mentioned. Without `--project`,
  the project of the current directory is used.
- **No sandbox:** pass `--no-sandbox` only when the user asks for an "elevated",
  "unsandboxed" or "no-sandbox" sidequest. The default stays sandboxed.
- **Instructions:** pass `--instructions <file>` to replace the default Agent
  Instructions block with the content of that file.
- **Context (stdin):** summarize the conversation so a fresh agent can pick up
  the work. See `references/template.md` for what the script adds around it.
  - What the problem or goal is
  - Relevant file paths (references only, never copied content)
  - Suggested skills (if any)
  - State the problem and the context. Do not read the repo: the new session
    does the research.
- **Delimiter:** always `<<'SIDEQUEST_EOF'` with the quotes. The context needs
  no escaping.

### Step 2 — Handle an unknown project

**Goal:** Recover when the project name is unknown.

**Exit criterion:** The command succeeded.

If the command exits 1 and prints JSON with `"status":"unknown"`, nothing was
created. `candidates` is a JSON array of `"projectName▮projectPath"` strings.
Pick the closest name (semantic match) and run the same command again with it.

If it prints "launch failed", read the log path it gives.

---

## Common Rationalizations

| Rationalization                                      | Reality                                                      |
| ---------------------------------------------------- | ------------------------------------------------------------ |
| "I'll copy content from the PRD/plan, it's easier"   | Don't duplicate — reference by path. Duplication goes stale. |
| "I'll check the repo first to write a better brief"  | Each call costs a full turn. The new session researches.     |
| "I'll write the file myself, then run the command"   | The script writes the document. That is a second turn.       |
| "I'll copy the Agent Instructions into the document" | The script adds them. Write only the context.                |

---

## Checklist

- [ ] Slug derived (at most 2 words, kebab-case)
- [ ] Context passed on stdin with `<<'SIDEQUEST_EOF'`
- [ ] Artifacts referenced by path, not duplicated
- [ ] Skills suggested for next session (if applicable)
- [ ] One `sidequest` command run, no other tool call before it
- [ ] Unknown project handled by running the same command again
