---
name: scheduled-jobs
description: Use when the user wants to run a script at a set date, once or repeatedly, or asks to schedule, list, pause, update or remove such a job on this machine.
---

# Scheduled Jobs

## Overview

Schedule scripts on this machine through the `job-*` helpers. Never touch
`crontab`.

## Vocabulary

- **Job**: a script that runs at a set date. Never say "cron", "crontab" or
  "timer".
- **One-shot**: runs once, deletes itself after a successful run. Default type.
- **Recurring**: repeats daily, weekly or monthly, from its start date.
- **State**: `scheduled`, `paused` or `expired`.
- **Last result**: `never`, `ok` or `failed`.
- **Run**: one execution of the script, identified by its start date.

## Core Workflow

### Step 1 — Use the helpers

**Goal:** Manage jobs with `job-*` helpers only.

**Exit criterion:** The job exists, changed or removed through a helper.

- DO NOT: run `crontab`, write a cron file or write a systemd unit by hand
- DO: use the helpers below, and read each one with
  `helper-documentation <name>`

## Commands

None yet. Later slices add the helpers here.

## Common Rationalizations

| Rationalization                   | Reality                                                        |
| --------------------------------- | -------------------------------------------------------------- |
| "`crontab -e` is faster"          | Jobs live in systemd units. A crontab entry is invisible here. |
| "I'll write the unit file myself" | Hand-written units are slow and error-prone. Use the helpers.  |

## Checklist

- [ ] No `crontab`, "cron" or "timer" in commands, docs or output
- [ ] Every job change went through a `job-*` helper
