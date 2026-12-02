# Download

The helpers that fetch a URL to a folder, on the laptop or on the NAS. The `dl`
command picks the **Engine**, and keeps the state of each **Download** in a
folder, so `dl-list` and `dl-cancel` can follow it later.

## Language

**Download**:

One URL fetched to one **Destination**. It has a unique id (`20260101-0930-a1f`:
date, minute, 3 hexadecimal characters), a title, an **Engine**, a **Host**, a
**State** and a folder `$OROSHI_FOLDER_STATE/dl/<id>` on the laptop. That folder
holds `meta.json`. The folder of the **Host** holds `output.log` and
`exit-code.txt`. Examples: `dl`, `dl-list`

_Avoid_: job, task, transfer, fetch

**Batch**:

The **Downloads** that come from one list file (`dl --list urls.txt`). Each URL
is its own **Download**, with its position (`batchIndex`) and the size of the
**Batch** (`batchSize`). A failing URL does not stop the **Batch**, but makes
`dl` exit non-zero at the end. A **Detached** **Batch** runs in one process per
**Host**, in sequence.

_Avoid_: job, queue, list, bulk

**Engine**:

The code that fetches one kind of URL. `dl` routes the URL by its domain, and
falls back to `wget` for any other:

- `wget` — any direct file URL
- `scribd` — `scribd.com`
- `youtube` — `youtube.com`
- `anyflip` — `anyflip.com`

An **Engine** can run on the NAS only when its `can-run-remote` predicate
succeeds. Only `wget` does. The others need the laptop.

_Avoid_: downloader, driver, handler, backend, provider

**Host**:

The machine where a **Download** runs. It is `local` for the laptop, or the SSH
name of the NAS (`hylea`). The `meta.json` of a **Download** always stays on the
laptop, whatever its **Host**.

_Avoid_: server, machine, node, remote

**Share**:

A folder of the NAS that the laptop mounts, seen as `//host/share`. The
`~/local/mount/hylea` mount is the **Share** `media`, which is `/volume2/media`
on the NAS. A path inside a mounted **Share** gives the **Host** and the
**Destination** on the NAS.

_Avoid_: mount, volume, drive, network folder

**Destination**:

The folder where the files of a **Download** end up. A **Download** that runs on
the NAS stores the folder on the **Host** (`/volume2/media/dir`). Other
**Downloads** store the current folder of the laptop, which is the mounted
folder when they start from a **Share**.

_Avoid_: target, output folder, save folder

**Work folder**:

The `files/` folder inside the folder of a **Download**. An **Engine** that
cannot run on the NAS, started from a **Share**, downloads there. When it
succeeds, its files move into the **Destination**. A failed move leaves them in
the **Work folder**, and the log says where they are. With `--attach`, a
**Download** has no **Work folder** and writes straight into the current folder.

_Avoid_: temp folder, staging folder, scratch folder

**Detached**:

A **Download** that runs in the background, in its own process group, and
survives the terminal. `dl` prints its id and returns at once. The launch
command is plain `sh`, because the NAS has no zsh when a launch starts.
`--detach` makes any **Download** **Detached**. A **Download** started from a
**Share** is **Detached** by default, and `--attach` keeps it in the foreground
on the laptop.

_Avoid_: background, daemon, nohup, async

**State**:

What a **Download** does now. It is one of six values:

- `running` — the process runs, or has not started yet
- `done` — the process exited with code 0, or the file is complete
- `failed` — the process exited with a non-zero code, or the file is incomplete
- `ended` — the process is gone with no exit code, and the size is unknown
- `cancelled` — `dl-cancel` stopped it, and the partial file stays
- `unreachable` — the **Host** does not answer, and the last known numbers stay

All values but `running` and `unreachable` are frozen in `meta.json`.
`dl-list-raw` reads `running` and `unreachable` again at each call.

_Avoid_: status, phase, stopped, finished, error, offline

**History**:

The set of **Downloads** that `dl-list` shows, finished or not. Each
**Download** stays in the **History** until a **Clear** removes it.

_Avoid_: log, archive, record

**Clear**:

The removal of every **Download** whose **State** is neither `running` nor
`unreachable`, because those two may still have a process. `dl-list --clear`
(alias `dllc`) does it, then lists what remains. A **Clear** deletes the folder
of each **Download**, but never the downloaded files.

_Avoid_: purge, prune, clean, delete

## Relationships

- A **Download** has exactly one **Engine**, one **Host**, one **Destination**
  and one **State**
- A **Download** belongs to zero or one **Batch**
- A **Batch** has one or more **Downloads**
- The **Engine** follows the domain of the URL, and is `wget` by default
- A **Download** runs on the **Host** only if its **Engine** can run remotely
- A **Download** on the NAS is always **Detached**
- A **Download** has a **Work folder** only when a laptop **Engine** starts from
  a **Share**
- A **Share** gives the **Host** and the **Destination** of a path in a mount
- Only a `queued`, `running` or `unreachable` **Download** can be cancelled. A
  `queued` one has no process: a `cancelled` marker in its folder makes the
  **Batch** skip it
- `dl-cancel` kills a process only if its command line holds the URL of the
  **Download**

## Commands

Four commands are public, autoloaded and in the PATH:

- `dl` — start a **Download** or a **Batch**
- `dl-list` — show the **Downloads** as a table (alias `dll`). With `--clear`
  (alias `dllc`), first remove the **Downloads** that are neither `running` nor
  `unreachable`
- `dl-list-raw` — print the **Downloads** one per line, separated by `▮`, for
  other scripts
- `dl-cancel` — stop a queued or running **Download**, by id or from a picker

Every other part of `dl` is a file sourced from `__lib/`, never autoloaded and
never called from the shell: `detach`, `history`, `host`, `icon`, `killer`,
`launcher`, `meta`, `preview`, `reader`, `router`, `state`, `url` and one
`engine-<name>` file per **Engine**.

Three autoloaded functions sit beside them, outside `dl`. `scribd-pdf-download`
is the script that the `scribd` **Engine** runs. `website-download` lives in the
same folder, but `dl` does not use it. `complete-dl-downloads` lists the queued
and running **Downloads** for the `dl-cancel` completion and picker.

## Flagged ambiguities

- "job" is banned in this domain. It belongs to the `job-*` helpers, which
  schedule scripts with systemd. A running **Download** is a **Download**, never
  a job.
- "mount" names the folder of the laptop, and **Share** names the folder of the
  NAS that it shows. A **Download** that runs on the NAS stores its
  **Destination** as the folder on the NAS.
- The URL of a **Download** can hold a token in its query string. No title,
  message or `dl-list` column shows it.
