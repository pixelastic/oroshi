---
name: blog
description: Use when user says "/blog", wants to pick a topic for a blog article, or gives a blog topic to write about. Shows archived topic candidates or takes free text, then launches the blog-writing sidequest.
---

# Blog

## Overview

Pick a blog topic, then launch a sidequest in the `blog` project where the
`blog-writer` skill writes the article.

Two flows: no argument shows candidates from archived worktrees. Free text skips
the candidates and the registry.

Each tool call costs one model turn. Do not explore the repo.

---

## Core Workflow

### Step 1 — Pick the topic

**Goal:** Know the slug and the Context of the sidequest.

**Exit criterion:** A slug and a Context are ready.

**Free text:** the user gave a topic.

1. Derive a kebab-case slug of at most 2 words. Ask only if the topic is
   unclear.
2. Use the user's text as Context.
3. Skip to Step 3. The registry stays untouched.

**No argument:**

1. Run `blog-topic-start`. It prints a JSON array of
   `{slug, project, date, archive}`. If the array is empty, say so and stop.
2. For each candidate, read `<archive>/COMMITS.md` and, when present,
   `<archive>/PRD.md`. Read the candidates in parallel.
3. Show one block per candidate:
   - slug, project, date
   - one sentence: what was done
   - one or two angle ideas for an article
4. Ask the user for one choice (or none) and the slugs to ignore for good.
   Unchosen and unignored candidates leave no trace.
5. If the user chose nothing and ignored nothing, stop.

### Step 2 — Record the choice

**Goal:** Persist the choice and the ignored slugs.

**Exit criterion:** `blog-topic-end` exited 0, or there was nothing to record.

```zsh
blog-topic-end --chosen <slug> --ignored <slug> --ignored <slug>
```

Pass only the options that apply. Skip this step when nothing was chosen or
ignored. If the user ignored slugs but chose none, stop after this step.

### Step 3 — Launch the sidequest

**Goal:** Open the blog sidequest.

**Exit criterion:** The command printed "Sidequest created in tab `<slug>`".

```zsh
sidequest <slug> --project blog --instructions <base directory>/references/sidequest.md <<'SIDEQUEST_EOF'
- Topic: <slug>
- Archive: <archive folder path>
SIDEQUEST_EOF
```

- **Instructions:** the absolute path of `references/sidequest.md`, next to this
  skill. Use the base directory shown when this skill loaded.
- **Context (stdin):** for a candidate, the topic and the archive folder path.
  For free text, the user's text, unchanged.
- **Delimiter:** always `<<'SIDEQUEST_EOF'` with the quotes.

If it exits 1 and prints `"status":"unknown"`, run it again with the closest
name from `candidates`. If it prints "launch failed", read the log path it
gives.

Stop after the success line. Do not start the article.

---

## Common Rationalizations

| Rationalization                                   | Reality                                                         |
| ------------------------------------------------- | --------------------------------------------------------------- |
| "I'll record the choice after the sidequest runs" | Record first. The sidequest launch ends the skill.              |
| "Free text still needs a registry entry"          | Free text has no archive. The registry stays untouched.         |
| "I'll draft the outline to help the sidequest"    | `blog-writer` interviews the user. Pass the topic and stop.     |
| "I'll write the angle ideas without reading"      | Read `COMMITS.md` and `PRD.md`. Ideas without them are generic. |

---

## Checklist

- [ ] Slug derived (kebab-case, at most 2 words)
- [ ] No argument: `blog-topic-start` run, candidates read and shown
- [ ] No argument: choice and ignored slugs collected
- [ ] No argument: `blog-topic-end` run when there was anything to record
- [ ] Free text: registry not touched
- [ ] `sidequest` run with `--project blog` and `--instructions`
- [ ] Stopped after the success line
