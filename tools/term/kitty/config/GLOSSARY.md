# Kitty Tab Bar

The Kitty Tab Bar is the visual layer that displays tabs and system indicators.
It has three independent subsystems — Statusbar timers, Redraw, and Reload —
each with a distinct trigger and cost.

## Language

**Tab Bar**:

The top bar in Kitty, containing tabs on the left and the Statusbar on the
right.

_Avoid_: tab line, top bar, header

**Statusbar**:

The right portion of the Tab Bar that displays auto-refreshing system indicators
(CPU, RAM, etc.) on their own independent timers.

_Avoid_: status line, right bar, system bar

**Redraw**:

An operation that reads state files from disk (e.g., Notification Tab List) to
pick up current runtime state, then forces the Tab Bar to re-render on the next
frame. Does not re-read definition files or Python sources.

_Avoid_: refresh, update, repaint

**Reload**:

An operation that re-reads all definition files (icons, colors, projects JSON
dist files) and re-imports Python source modules, then triggers a Redraw. Only
needed when definitions change (new project, color change, code edit).

_Avoid_: refresh, redraw, reset

**State File**:

A file reflecting current runtime state, written by external tools during normal
machine usage (e.g., Notification Tab List). Read on every Redraw.

_Avoid_: config file, data file

**Definition File**:

A file defining the Tab Bar's appearance or behaviour (icons/colors/projects
JSON dist files, Python sources). Read only on Reload; changes rarely.

_Avoid_: config file, state file

**Redraw Beacon**:

A file whose presence on disk signals that a Redraw is needed; written by
`kitty-redraw`, detected by the Tab Bar Python at the next render cycle, then
immediately deleted. Lives at `$OROSHI_FOLDER_CACHE/kitty/beacons/redraw`.

_Avoid_: beacon, refresh file, trigger file, flag file

**Reload Beacon**:

A file whose presence on disk signals that a Reload is needed; written by
`kitty-reload`, detected by the Tab Bar Python at the next render cycle, then
immediately deleted. Lives at `$OROSHI_FOLDER_CACHE/kitty/beacons/reload`.

_Avoid_: beacon, refresh file, trigger file, flag file

**OS Window**:

The Kitty window of the desktop, which holds the Tab Bar and the tabs. It has
the keyboard focus or it does not. Oroshi assumes a single OS Window.

_Avoid_: Kitty window, main window, application window

**Tab**:

A page of the OS Window, shown in the Tab Bar, that holds one or more Windows. A
Tab is active or inactive; it is never focused.

_Avoid_: page, focused tab

**Active Tab**:

The Tab that the OS Window currently displays, whether or not the OS Window has
the focus.

_Avoid_: focused tab, selected tab, visible tab

**Current Tab**:

The Tab that contains the Current Window, which is the Tab a script runs in.

_Avoid_: caller tab, requester tab, own tab

**Window**:

A split of a Tab, as Kitty names it.

_Avoid_: pane, split, OS window

**Active Window**:

The Window that is active in the Active Tab.

_Avoid_: focused window, selected window

**Current Window**:

The Window a script runs in, identified by `$KITTY_WINDOW_ID`.

_Avoid_: own window, caller window

**Tab ID**:

The integer identifier assigned by Kitty to a tab, unique among all currently
open tabs.

_Avoid_: tab index, window ID, tab number

**Notify**:

The action of alerting the user that something happened in a tab. A Notify plays
an optional sound (respects sound-mode) and adds a Notification Marker to the
tab. Triggered by hooks (e.g., Claude Code's `stop` and `notification` hooks)
when the OS Window has no focus or the tab is not the Active Tab.

_Avoid_: alert, ping

**Marker**:

A small UTF-8 symbol appended as a suffix to a tab's title in the Tab Bar,
conveying information about the tab at a glance. Three kinds exist: Notification
Marker, Fullscreen Marker, and Status Marker. A tab can display multiple markers
simultaneously (e.g., fullscreen + notification).

_Avoid_: badge, indicator, tag, icon

**Notification Marker**:

A Marker signalling that something happened in a tab while the user was away.
Added by a Notify. Auto-cleared after a short delay once the user activates the
tab.

_Avoid_: attention marker, attention icon, notification icon, alert icon

**Fullscreen Marker**:

A Marker shown when a tab is in fullscreen mode (Kitty's `stack` layout).
Appears and disappears automatically based on layout state.

_Avoid_: fullscreen icon, fullscreen badge, stack indicator

**Status Marker**:

_(Planned)_ A Marker indicating the current status of a tab (e.g., paused,
grill-me session, running). A tab can only have one Status Marker at a time —
setting a new one replaces the previous. Can be set manually or
programmatically.

_Avoid_: activity marker, mode marker, skill marker

**Notification Tab List**:

A plain-text State File listing the Tab IDs that currently carry a Notification
Marker, one `tabId` per line; read by the Tab Bar Python once per render cycle
(at the start of each Redraw). Lives at
`$OROSHI_FOLDER_CACHE/kitty/notification`.

_Avoid_: attention file, attention list, notification file

**Window Watcher**:

The thin Kitty watcher file `window_watcher.py`, registered once with the
`watcher` option. Kitty caches a watcher file by path, so it holds no logic: on
each window close it reloads **Window Close** and calls it.

_Avoid_: ai tab watcher, close hook file

**Window Close**:

The module `lib/window_close.py` that holds all close logic. It skips closes
caused by a Kitty quit or an OS window close, runs the **Window Close Hook**,
and, when the closed window was the last of its tab, runs the **Tab Close
Hook**.

_Avoid_: close handler, watcher logic

**Window Close Hook**:

An extension point of **Window Close**, called for each closed window. Does
nothing by default.

_Avoid_: window callback

**Tab Title**:

The full title of a **Tab**: a **Display Name**, optionally followed by `▮` and
the **Tab Metadata**, as in `<displayName>▮<kind>:<id>/<slug>`. Kitty keeps it
with the tab, so it is still readable when the tab closes.

_Avoid_: tab name, tab label, window title

**Display Name**:

The part of the **Tab Title** before the first `▮`. The **Tab Bar** shows it. It
is mandatory.

_Avoid_: tab name, visible title, label

**Tab Metadata**:

The part of the **Tab Title** after the first `▮`. It holds the kind of the tab
(sidequest, tangent or worker) and its identity, as `<kind>:<identity>`. It is
optional: a tab without it is a plain tab. The **Tab Bar** does not show it.

_Avoid_: tab variables, user variables, tab tags, hidden title

**Tab Close Hook**:

An extension point of **Window Close**, called with the **Tab Title** of the
last window of a closed tab. Reads the kind and the identity from the **Tab
Metadata**. Ends a tangent or a worker; does nothing for sidequest and plain
tabs.

_Avoid_: last window hook

## Relationships

- The **Tab Bar** contains one **Statusbar** and zero-or-more tabs
- The **Statusbar** updates independently of **Redraw** and **Reload** via its
  own timers
- A **Reload** always triggers exactly one **Redraw**
- A **Redraw** may or may not be preceded by a **Reload**
- `kitty-redraw` writes exactly one **Redraw Beacon** to trigger a **Redraw**
- `kitty-reload` writes exactly one **Reload Beacon** before triggering a
  **Redraw**
- The Tab Bar Python reads the **Redraw Beacon** and **Reload Beacon** at most
  once per render cycle, then deletes them
- A **Notify** adds a **Notification Marker** to a tab and optionally plays a
  sound
- A **Notify** only fires when the **OS Window** has no focus, or when the
  target **Tab** is not the **Active Tab**
- The **Notification Tab List** is a **State File** — read once per render cycle
  (at the start of each **Redraw**); its content determines which tabs display a
  **Notification Marker**
- A **Notification Marker** is shown on a tab if and only if its **Tab ID** is
  present in the **Notification Tab List**
- A **Notification Marker** is auto-cleared after a short delay once the user
  activates the tab
- An **OS Window** has one or more **Tabs**, and exactly one of them is the
  **Active Tab**
- A **Tab** has one or more **Windows**; the **Active Window** is the active
  **Window** of the **Active Tab**
- The **Current Window** is in exactly one **Tab**, the **Current Tab**
- The **Current Tab** may be inactive, for example when a worker runs in the
  background
- The **Current Window** equals the **Active Window** only when its **Tab** is
  the **Active Tab** and it is the active **Window** of that **Tab**
- A **Marker** is one of three kinds: **Notification Marker**, **Fullscreen
  Marker**, or **Status Marker**
- A tab can have at most one **Status Marker** at a time; setting a new one
  replaces the previous
- A **Tab** has exactly one **Tab Title**, made of one **Display Name** and
  zero-or-one **Tab Metadata**
- The **Tab Title** splits on its first `▮`: the **Display Name** comes before
  it, the **Tab Metadata** after it
- The **Tab Bar** shows the **Display Name** and never the **Tab Metadata**
- The **Tab Close Hook** reads the **Tab Metadata** of the closed tab's **Tab
  Title**; a tab without **Tab Metadata** is a plain tab and ends nothing

## Flagged ambiguities

- "refresh" was used informally to mean both **Redraw** (visual only) and
  **Reload** (data + visual) — resolved: these are distinct operations with
  distinct scripts (`kitty-redraw` vs `kitty-reload`).
- The existing script `kitty-refresh` conflated both concepts — it is renamed
  `kitty-reload` as part of this project.
- "beacon" alone was considered — rejected in favour of **Redraw Beacon** /
  **Reload Beacon** to make the association with each operation explicit.
- Claude Code has its own hook named `notification` — this is Claude Code's
  internal naming. Our **Notify** is the action that any hook (including Claude
  Code's `stop` and `notification` hooks) can trigger.
- "focused" was used for both the **OS Window** and a **Tab** — resolved: only
  the **OS Window** has the focus; a **Tab** is active or inactive. "Focused
  tab" is retired, and `kitty-tab-focused` becomes `kitty-tab-is-active`.
- `kitty-tab-id` and `kitty-window-id` mixed the **Current** and **Active**
  notions — resolved: they split into `kitty-tab-current-id`,
  `kitty-tab-active-id`, `kitty-window-current-id`, `kitty-window-active-id` and
  `kitty-window-id-by-name`.
- "caller tab" and "requester tab" named the **Current Tab** — resolved: only
  **Current Tab** remains.
- Helpers read `.[0]`, so Oroshi assumes a single **OS Window**. With several,
  each would have its own **Active Tab**.

## Example dialogue

> **Dev:** "When should I call `kitty-reload` vs `kitty-redraw`?" **Domain
> expert:** "Use **Reload** when a definition file changed (new project, color
> tweak, Python code edit). Use **Redraw** when only runtime state changed
> (e.g., the **Notification Tab List** was updated) — it reads state files and
> re-renders without touching definitions."

> **Dev:** "Does the **Statusbar** update when I call `kitty-redraw`?" **Domain
> expert:** "No — the **Statusbar** runs on its own timers, completely
> independent of **Redraw** and **Reload**."

> **Dev:** "What happens when Claude finishes answering in a background tab?"
> **Domain expert:** "The `stop` hook fires a **Notify** — it plays a sound (if
> sound-mode allows) and adds a **Notification Marker** to the tab. When you
> switch to that tab, the **Notification Marker** auto-clears after a short
> delay."

> **Dev:** "A worker finishes while I read another tab. Which tab gets the
> **Notification Marker**?" **Domain expert:** "The **Current Tab** of the
> worker, because its script runs there. It is not the **Active Tab**, so the
> **Notify** adds the marker."

> **Dev:** "I am in another application and the worker's tab is the **Active
> Tab**. Does the **Notify** fire?" **Domain expert:** "Yes — the **OS Window**
> has no focus, so the **Notify** adds the marker even on the **Active Tab**."
