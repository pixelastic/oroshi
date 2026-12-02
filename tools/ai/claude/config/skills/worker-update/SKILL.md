---
name: worker-update
description: Use when a worker finished, when user says "/worker-update", or when asked to read worker results. Runs `worker-update` and acts on the printed results of closed workers.
---

# Worker Update

## Overview

Act on the results of the workers that finished since the last update.

## Core Workflow

### Step 1 — Fetch and act

**Goal:** Bring the worker results into this session and act on them.

**Exit criterion:** `worker-update` ran and every printed result handled.

Run `worker-update`. It prints the `conclusion.md` of each closed worker under
its slug, and marks each as acknowledged. It prints nothing when there is none.
To read acknowledged results again, run `worker-update --acknowledged`.

Act on the output. Do not read any file: the output holds the full results. A
line "Ended without a conclusion" means the user closed that worker's tab by
hand. Tell the user, and do not look for a file.

## Common Rationalizations

| Rationalization                      | Reality                                                      |
| ------------------------------------ | ------------------------------------------------------------ |
| "I'll guess the result from the tab" | Only `worker-update` prints the results and marks them read. |
| "I'll read `conclusion.md` myself"   | The script already prints it. Reading it again adds nothing. |

## Checklist

- [ ] `worker-update` run
- [ ] Every printed result acted on
