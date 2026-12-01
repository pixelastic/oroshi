# Tangent Brief Template

Sections marked **[VERBATIM]** must be copied exactly as written — do not
paraphrase or reorder. Sections marked **[DYNAMIC]** must be filled in from the
conversation context.

Keep the brief short. Copy no conversation history. Reference files by path.

---

```markdown
# Tangent — <title> [DYNAMIC]

## Agent Instructions [VERBATIM]

1. Create your `session-<session-id>` marker file, as the first line of this
   file says. Do it before anything else.
2. Read this document.
3. Summarize back to the user: the question, the context, and the constraints.
4. Discuss this one question with the user. Do not implement anything. Do not
   widen the scope.
5. When the user asks to conclude, write `conclusion.md` next to this file:
   the decision first, then the reasons, then the open points. Keep it short
   and self-sufficient, so a reader who skipped the discussion can act on it.
6. Run `tangent-end`.

---

## Question [DYNAMIC]

- One question, in one or two sentences.

## Context [DYNAMIC]

- Only what the question needs, in a few lines.
- Relevant file paths (references only, never copied content).
- Suggested skills (if any).

## Constraints [DYNAMIC]

- Decisions already made that the discussion must respect.
- Anything out of scope.
```
