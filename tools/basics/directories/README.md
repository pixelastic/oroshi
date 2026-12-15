# Directories

The `install` script next to this file creates the folders under `~/local`. Each
folder has one role and one sandbox rule.

| Folder      | Role                                                              | Sandbox access                                        |
| ----------- | ----------------------------------------------------------------- | ----------------------------------------------------- |
| `mount`     | network and cloud drives (`gdrive`, `hylea`, `s3`)                | none                                                  |
| `bin`       | symlinks to executables                                           | read, write, execute                                  |
| `opt`       | clones that are executed, downloaded binaries                     | read, write, execute                                  |
| `clone`     | clones that are only read, never executed                         | read, write                                           |
| `dev`       | `algolia`, `pixelastic.com`, `projects`, `rp`, `talks`            | launch folder, plus folders listed in linked projects |
| `plans`     | PRDs and issues of the worktrees                                  | read, write                                           |
| `state`     | the oroshi state folder: session dumps, backups                   | read, write                                           |
| `vault`     | sensitive data, out of reach of agents; one subfolder per service | none, ever                                            |
| `worktrees` | sidequest worktrees                                               | read, write, execute                                  |
| `scratch`   | throw-away agent scripts                                          | read, write, execute                                  |
| `tmp`       | the user's default drop folder                                    | read, write; launch folder also executes              |

## `opt` or `clone`

Ask one question: does anything execute or source this?

- **Yes** → `opt`. This covers clones that are built and run, downloaded
  binaries, and sourced plugins.
- **No** → `clone`. This covers repos that are only read, never executed.

The sandbox can write to `opt` and `bin`, because a tool that installs software
needs it. An agent that writes there can plant code that the owner later runs
outside the sandbox. That risk is accepted, see the
[sandbox README](../../../private/tools/term/sandbox/__docs/README.md). Nothing
in `clone` ever runs, so the same write access carries no such risk there.

## Folders

### `bin`

Holds symlinks to executables, one per command, pointing into `opt`.

- Goes in: symlinks.
- Does not go in: real files, clones, binaries.

### `opt`

Holds software that is executed or sourced.

- Goes in: clones that are built and run, downloaded binaries, sourced plugins.
- Does not go in: clones that are only read (use `clone`), config files (use the
  oroshi repo).

### `clone`

Holds repos that are cloned to be read.

- Goes in: reference repos, upstream sources to browse.
- Does not go in: anything that is built, run or sourced (use `opt`), the
  owner's own projects (use `dev`).

### `dev`

Holds the owner's projects: `algolia`, `pixelastic.com`, `projects`, `rp` and
`talks`. An agent gets access to the folder it is launched in, plus the projects
that are linked to it.

- Goes in: projects that the owner works on.
- Does not go in: clones of other people's repos (use `clone` or `opt`).

### `plans`

Holds the PRD and issues of each worktree, one folder per worktree. The
`OROSHI_FOLDER_PLANS` variable points here.

- Goes in: plan folders created by `/plan`.
- Does not go in: code, throw-away files.

### `state`

Holds the oroshi state folder: session dumps and backups. The sandbox cannot
execute from it.

- Goes in: data that must persist.
- Does not go in: executables, throw-away files (use the cache folder).

**Never purge `state` as a whole.** It holds data that exists nowhere else.
Delete specific entries only.

### `vault`

Holds sensitive data that no agent may read: the OAuth tokens and the Google
client credentials. The `OROSHI_FOLDER_VAULT` variable points here. It has one
subfolder per service (`google`, `bluesky`). No sandbox concern grants it, and
it stays outside `state` because Landlock refuses a deny inside an allowed
folder.

- Goes in: tokens and client credentials, one subfolder per service.
- Does not go in: data an agent needs (use `state`).

### `worktrees`

Holds the worktrees that sidequests create.

- Goes in: git worktrees.
- Does not go in: main checkouts (use `dev`).

### `scratch`

Holds throw-away scripts that agents write and run.

- Goes in: debug scripts, one-off explorations.
- Does not go in: anything worth keeping.

### `mount`

Holds the mount points of remote drives: `gdrive`, `hylea` (the NAS) and `s3`.

- Goes in: empty folders that a mount command fills.
- Does not go in: real files, because they hide behind the mount.

### `tmp`

The owner's default drop folder.

- Goes in: downloads, files that wait to be sorted.
- Does not go in: oroshi state (use `state`).

## State and cache

When a script writes runtime data to disk, pick the folder by whether the data
must survive a reboot.

| Variable               | Path                | Survives reboot?                          | Use for                                                                          |
| ---------------------- | ------------------- | ----------------------------------------- | -------------------------------------------------------------------------------- |
| `$OROSHI_FOLDER_STATE` | `$HOME/local/state` | Yes                                       | Data that must persist: session dumps, saved layouts, caches worth keeping       |
| `$OROSHI_FOLDER_CACHE` | `/tmp/oroshi`       | No — lost on reboot or 30-day age cleanup | Throw-away runtime files: sockets, PID/uuid markers, beacons, notification lists |

Default to `STATE`. Reach for `CACHE` only when losing the file on reboot is
harmless (or desirable, as with stale sockets).
