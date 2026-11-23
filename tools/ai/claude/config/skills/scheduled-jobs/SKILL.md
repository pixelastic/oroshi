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

### Step 1 — Explain before adding

**Goal:** The user knows what `job-add` will schedule.

**Exit criterion:** The user confirmed the name, date, recurrence and script.

- DO: explain the job before `job-add`: its name, its date, its recurrence
  (one-shot, daily, weekly or monthly) and its script
- DO NOT: add the job before the user confirms

Skip this step for any command other than `job-add`.

### Step 2 — Use the helpers

**Goal:** Manage jobs with `job-*` helpers only.

**Exit criterion:** The job exists, changed or removed through a helper.

- DO NOT: run `crontab`, write a cron file or write a systemd unit by hand
- DO: use the helpers below, and read each one with
  `helper-documentation <name>`

## Commands

Every helper below runs without a prompt. Dates look like `"2026-12-01 09:30"`.

- `job-add`: add a one-shot or recurring job
  - `job-add --name scan --date "2026-12-01 09:30" --script ./scan.sh --weekly`
- `job-list`: list jobs, `--json` for JSON
  - `job-list scan --json`
- `job-update`: change the date, script or recurrence
  - `job-update --name scan --script ./other.sh`
- `job-pause`: stop a job, keep its files
  - `job-pause scan`
- `job-resume`: start a paused job again
  - `job-resume scan`
- `job-trigger`: run a job now and print the run start date
  - `job-trigger scan`
- `job-remove`: delete a job, keep its history
  - `job-remove scan`
- `job-run-list`: list the runs of one job
  - `job-run-list --name scan`
- `job-run-read`: read one run as JSON, the last one by default
  - `job-run-read --name scan --index -2`

- `job-add` takes `--daily`, `--weekly` or `--monthly` for a recurring job.
  Without one, the job is a one-shot.
- `job-add` and `job-update` take `--debug` to keep the output files of
  successful runs. `job-update` takes `--no-debug` to stop.
- `job-update --once` turns a recurring job into a one-shot.
- `job-run-read` takes `--index N` (from 1, or from -1 for the last) or
  `--date "YYYY-MM-DD HH:MM:SS"`, never both.
- `job-list-raw` and `job-run-list-raw` print machine-readable lines. Prefer
  `job-list --json` and `job-run-read`.
- A job wakes the machine from suspend. A run missed while the machine was off
  is lost.

## Common Rationalizations

| Rationalization                   | Reality                                                        |
| --------------------------------- | -------------------------------------------------------------- |
| "`crontab -e` is faster"          | Jobs live in systemd units. A crontab entry is invisible here. |
| "I'll write the unit file myself" | Hand-written units are slow and error-prone. Use the helpers.  |

## Checklist

- [ ] No `crontab`, "cron" or "timer" in commands, docs or output
- [ ] Every job change went through a `job-*` helper
- [ ] The user confirmed name, date, recurrence and script before `job-add`
