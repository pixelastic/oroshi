# Worker Brief Template

Sections marked **[VERBATIM]** must be copied exactly as written — do not
paraphrase or reorder. Sections marked **[DYNAMIC]** must be filled in from the
conversation context.

Keep the brief short. Copy no conversation history. Reference files by path.

---

```markdown
# Worker — <title> [DYNAMIC]

## Agent Instructions [VERBATIM]

1. Create your `session-<session-id>` marker file, as the first line of this
   file says. Do it before anything else.
2. Read this document.
3. Do the task. Load the matching language-writer skills (`/zsh-writer`,
   `/js-writer`, …) before you write code.
4. When a decision is missing from this brief and blocks the work, ask the user
   in this tab at once. Do not guess.
5. When a doubt does not block the work, note it and keep going. Do not guess
   silently.
6. Run the tests and the linter on the files you touched. Repeat until they
   pass.
7. Never commit.
8. Before you write `conclusion.md`, ask the user all your noted doubts in one
   message, in this tab. When the user answers "I don't know" or "decide
   yourself", pick the safest option and record it as a decision taken, with
   its reason.
9. Write `conclusion.md` next to this file, in the format below. It holds no
   open question.
10. Run `worker-end`.

### conclusion.md format

- First line: `DONE`, or `PARTIAL: <reason>`. When you cannot make the tests or
  the linter pass, write `PARTIAL`.
- What changed: one line per file, with its path.
- What you learned: deviations from this brief, decisions the user took while
  you worked, and surprises worth passing on.

Write no test or lint section. There is no length limit.

---

## Goal [DYNAMIC]

- One or two sentences: what the worker must achieve.

## Decisions [DYNAMIC]

- Decisions already made that the worker must follow.

## Files [DYNAMIC]

- Paths the worker reads or edits (references only, never copied content).
- Suggested skills (if any).

## Done criterion [DYNAMIC]

- How the worker knows the task is complete.

## Constraints [DYNAMIC]

- Anything out of scope.
```
