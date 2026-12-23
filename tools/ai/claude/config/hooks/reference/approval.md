# Approval

How the hooks answer Claude Code about a tool call, and what they remember of
the user's answers.

## Language

**auto-approve**: The hook output that lets a tool call proceed without
prompting the user. Maps to `permissionDecision: "allow"`. _Avoid_: auto-allow,
silent-approve, bypass

**ask with reason**: The hook output that hands a tool call to the user for a
decision (Allow / Deny) and names every rejected command. Each name carries a
moon showing its **approval count**: no symbol at count 0, `🌓` at 1, `🌕` at 2
or more (e.g. `❌ /usr/bin/grep 🌕, wget ❌`). Maps to
`permissionDecision: "ask"`. _Avoid_: ask user, escalate, warn-ask

**approval request**: The rejected commands of an **ask with reason** dialog,
waiting for the user's answer. `preToolUse-Bash` opens it, `postToolUse-Bash`
closes it. _Avoid_: approval pending, asked commands, pending list, queue

**approval count**: How many times, in the current session, the user approved a
given rejected command. _Avoid_: accept count, allow count, approval score

**session allow-list**: An allow-list scoped to the current session. A command
enters it on its 3rd approval; a command in it is an **allow** like any other.
_Avoid_: session whitelist, temporary allow

**approval memory**: What the hooks remember of the user's approvals of rejected
commands. It owns the **approval request** entries, the **approval count** and
the **session allow-list**. _Avoid_: trusted commands, command trust, learning

**tool use id**: The identifier of one tool call. It is the same in the pre and
post events of that call, so it links them. _Avoid_: call id, request id

## Relationships

- Each **allow** (see [Solkan](./solkan.md)) produces exactly one
  **auto-approve**; each **reject** produces exactly one **ask with reason** (a
  maybe — the human decides).
- The human is the only actor who can say a final "no" — through the **ask with
  reason** dialog.
- Each **ask with reason** opens an **approval request** (`preToolUse-Bash`, one
  entry per rejected command), keyed by its **tool use id** so the post event
  can find it; each **allow** writes none.
- A post event (`PostToolUse` or `PostToolUseFailure`) for a **tool use id**
  means the user said Yes: `postToolUse-Bash` increments the **approval count**
  of every command in its **approval request**, then closes that request. When
  the user says No, no post event fires, so no count changes.
- **Approval memory** joins the two hooks of the Bash pipeline:
  `preToolUse-Bash` opens the **approval request**, `postToolUse-Bash` counts.
- A command whose **approval count** reaches 3 joins the **session allow-list**:
  from then on, **Solkan** **allow**s it and it no longer appears in **ask with
  reason**.
- `preToolUse-Monitor` produces **auto-approve** on **allow** and **ask with
  reason** on **reject**. It writes no **approval request** entry and keeps no
  **approval count**, so **approval memory** never counts a `Monitor` command.
  Monitor still honours the **session allow-list**.
- Session state lives in `$CLAUDE_SESSION_DIR/state.json`, the **session
  allow-list** next to it; both owned by `lib/approval-memory.zsh`. Without a
  session id, nothing is recorded.

## Flagged ambiguities

- **allow** (**Solkan** decision) vs **auto-approve** (hook output): distinct
  layers — **Solkan** classifies the command; the hook translates that into a
  Claude Code response.
- **reject** (**Solkan** decision) vs **ask with reason** (hook output): same
  distinction — **reject** does not mean "block", it means "escalate to the
  user".

## Rm check workaround

Temporary. Claude Code runs a built-in removal check on Bash commands. When it
cannot read a command, it prompts, even if the command deletes nothing.
`permissionRequest-Bash` refuses that prompt, so an unattended run does not
wait. All the logic lives in `lib/rm-check.zsh`.

### Terms

**rm check**: The built-in removal check of Claude Code, and the prompt it
raises. _Avoid_: removal guard, rm prompt

**refusal**: The hook output that denies the prompt and tells Claude to resend
the command in plain syntax. Maps to `behavior: "deny"`. _Avoid_: reject (that
is a **Solkan** decision)

**silence**: The hook prints nothing, so the prompt stays and the user answers.
_Avoid_: skip, pass-through

### Decision table

The hook runs for every `Bash` permission prompt, and is not told why the prompt
appeared. It never answers `allow`.

| Solkan verdict | `rm` found | Refusals in window | Hook answer | Journaled |
| -------------- | ---------- | ------------------ | ----------- | --------- |
| Rejected       | any        | any                | silence     | no        |
| Allowed        | yes        | any                | silence     | yes       |
| Allowed        | no         | fewer than 3       | refusal     | yes       |
| Allowed        | no         | 3 or more          | silence     | yes       |

### Limit

At most 3 refusals per session in 10 minutes, so a rewrite loop cannot run on. A
session and its subagents share this limit. The journal is the only state: the
hook counts its `deny` lines and ignores malformed ones. If the journal cannot
be written, the limit does not apply.

### Journal

`$OROSHI_FOLDER_STATE/claude/rm-check.jsonl`, one JSON object per line: `date`,
`sessionId`, `agentId`, `cwd`, `command`, `decision` (`deny` or `silent`).

### Upstream issues

In `anthropics/claude-code`:

- [#119764](https://github.com/anthropics/claude-code/issues/119764)
- [#119888](https://github.com/anthropics/claude-code/issues/119888)
- [#104925](https://github.com/anthropics/claude-code/issues/104925)
- [#112025](https://github.com/anthropics/claude-code/issues/112025)

### Removal

Once the upstream issues are fixed, from `tools/ai/claude/config/`:

1. Remove the `PermissionRequest` entry from `settings.json`.
2. Delete `hooks/permissionRequest-Bash`.
3. Delete `hooks/lib/rm-check.zsh`.
4. Delete `hooks/__tests__/permissionRequest-Bash.bats` and
   `hooks/__tests__/lib/rm-check.bats`.
5. Delete this section of `hooks/reference/approval.md`.
