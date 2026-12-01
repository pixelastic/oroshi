---
name: tangent
description: Use when user asks to open a tangent, or to discuss one question on the side without bloating the current session. Writes a short brief with a Purpose and opens a new Kitty tab with its own Claude session, which starts a grill-me interview and ends with a written conclusion.
---

# Tangent

## Overview

Open a focused side discussion in a new Kitty tab, in the current directory,
with no worktree. The tangent shows a Purpose and the question, then starts
`/grill-me noMenu`. It ends with a short conclusion that the main session reads
through `/tangent-update`.

A tangent is not a sidequest. A sidequest is code work in a new worktree. A
tangent is a discussion with a conclusion.

---

## Core Workflow

### Step 1 — Write the brief

**Goal:** Give the tangent just enough to start, with no history copied.

**Exit criterion:** Brief written at
`~/local/tmp/oroshi/claude/tangents/<slug>.md`.

- **Slug:** derive a kebab-case slug of at most 2 words from the question.
- Follow `references/template.md`.
- Copy **[VERBATIM]** sections word-for-word; fill in **[DYNAMIC]** sections
  from the conversation.
- Write the **Purpose** in one or two sentences: why the tangent exists. The
  tangent agent prints it before the question.
- Reference files by path. Never copy their content.

### Step 2 — Start the tangent

**Goal:** Open the tab.

**Exit criterion:** `tangent-start` succeeded.

Run `tangent-start <filepath>` once per brief. For several questions, write one
brief per question and run `tangent-start` once for each. Then output: "Tangent
opened in tab `<slug>`".

---

## Common Rationalizations

| Rationalization                                    | Reality                                                            |
| -------------------------------------------------- | ------------------------------------------------------------------ |
| "I'll paste the conversation so far, it's safer"   | The brief must stay short. Reference files and state the question. |
| "I'll put two questions in one tangent"            | One tangent, one question. Open two tangents instead.              |
| "The brief file is enough, no need for the script" | Without `tangent-start`, no state folder and no tab exist.         |

---

## Checklist

- [ ] Slug derived (at most 2 words, kebab-case)
- [ ] Brief at `~/local/tmp/oroshi/claude/tangents/<slug>.md`
- [ ] `## Agent Instructions` section is verbatim and first in the brief
- [ ] Brief holds a Purpose (one or two sentences) and one question, no copied
      history
- [ ] Files referenced by path, not duplicated
- [ ] `tangent-start <filepath>` run once per brief
- [ ] Output "Tangent opened in tab `<slug>`"
