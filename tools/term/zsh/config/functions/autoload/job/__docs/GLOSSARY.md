# Job

The helpers that let a shell or an agent schedule a script on this machine. They
hide systemd user units behind the `job-*` commands.

## Language

**Job**:

A script that runs at a set date, once or repeatedly. It has a unique name that
never changes, a **Schedule**, a **State** and a **Last result**. Examples:
`job-add`, `job-list`

_Avoid_: cron, crontab, cron job, timer, task

**One-shot**:

A **Job** that runs once, at its date. It is the default type. After a
successful **Run**, it deletes its own files. A **One-shot** that failed or
never ran stays in the list.

_Avoid_: single, once-off

**Recurring**:

A **Job** that repeats from its start date, daily, weekly or monthly. It stays
after each **Run** and keeps its **Schedule**. A monthly **Recurring** job on
day 29, 30 or 31 skips the months that lack that day.

_Avoid_: repeating, periodic, cron

**Schedule**:

The full date (`YYYY-MM-DD HH:MM`) of the first **Run**, plus the recurrence of
a **Recurring** job. A **Recurring** job with a past start date begins at its
next occurrence.

_Avoid_: cron expression, crontab, timer, trigger

**State**:

What a **Job** does now. It is one of three values:

- `scheduled` — the **Job** waits for its next **Run**
- `paused` — the **Job** stays in the list and never runs until resumed
- `expired` — a **One-shot** whose date passed with no successful **Run**

_Avoid_: status, active, enabled, disabled

**Last result**:

How the last **Run** of a **Job** went. It is one of three values:

- `never` — the **Job** has no **Run** yet
- `ok` — the last **Run** exited with code 0
- `failed` — the last **Run** exited with a non-zero code

A `failed` result also carries the exit code, the time and the count of
consecutive failures.

_Avoid_: status, outcome, health

**Run**:

One execution of a **Job** script, scheduled or triggered. The start date, to
the second, identifies it and names its output files. Each run adds one line to
the history.

_Avoid_: execution, invocation, tick

## Relationships

- A **Job** is either a **One-shot** or **Recurring**, never both
- A **Job** has exactly one **Schedule**, one **State** and one **Last result**
- A **Job** has zero or more **Runs**
- A **Job** with zero **Runs** has the **Last result** `never`
- An `expired` **Job** is always a **One-shot**
- A successful **Run** deletes a **One-shot** and keeps a **Recurring** job

## Flagged ambiguities

- "cron", "crontab" and "timer" are banned in helper names, docs and output. The
  backend is systemd, but the word for the user is "job". An agent must never
  write to `crontab`.
