---
name: tangent-update
description: Use when a tangent concluded, when user says "/tangent-update", or when asked to read tangent conclusions. Prints the conclusion paths of closed tangents and reads them.
---

# Tangent Update

## Overview

Read the conclusions of the tangents that concluded since the last update.

## Core Workflow

### Step 1 — Fetch

**Goal:** List the conclusions to read.

**Exit criterion:** `tangent-update` ran.

Run `tangent-update`. It prints one `conclusion.md` path per closed tangent and
marks each as acknowledged. It prints nothing when there is none. To read
acknowledged conclusions again, run `tangent-update --acknowledged`. A line
"ended without a conclusion" means the user closed that tangent's tab by hand.
Tell the user, and do not read a file for it.

### Step 2 — Read

**Goal:** Bring the conclusions into this session.

**Exit criterion:** Every printed file read.

Read every printed file.

## Common Rationalizations

| Rationalization                          | Reality                                                     |
| ---------------------------------------- | ----------------------------------------------------------- |
| "I'll guess the conclusion from the tab" | Only `tangent-update` prints the paths and marks them read. |

## Checklist

- [ ] `tangent-update` run
- [ ] Every printed conclusion read
