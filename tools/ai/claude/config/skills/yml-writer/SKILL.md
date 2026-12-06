---
name: yml-writer
description: Use when writing or modifying YAML files.
---

# YAML Writer

## Overview

Write and lint YAML files consistent with my conventions.

YAML is a configuration language — no test workflow, no TDD.

Use `.yml` as the file extension, not `.yaml`.

## Core Workflow

### Step 1 — Modify the file

**Goal:** Make the requested change.

**Exit criterion:** File has the intended content.

### Step 2 — Lint

**Goal:** Automated style gate.

**Exit criterion:** Lint passes.

- Run `yml-lint --fix <file>` on any modified `.yml` files
- Fix **every** violation, including pre-existing ones.

## Common Rationalizations

| Rationalization                        | Reality                                                                          |
| -------------------------------------- | -------------------------------------------------------------------------------- |
| "The YAML looks fine, no need to lint" | `yml-lint --fix` catches formatting issues you won't spot visually. Always lint. |
| "I'll fix the lint errors later"       | Lint after every modification. Later never comes.                                |
| "`.yaml` and `.yml` are the same"      | Same format, but my tools only handle `.yml`. Use `.yml`.                        |

## Checklist

- [ ] File is valid YAML
- [ ] File extension is `.yml`
- [ ] `yml-lint --fix <file>` run, all violations fixed
