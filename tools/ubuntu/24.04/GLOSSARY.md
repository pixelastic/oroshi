# Ubuntu desktop

The GNOME desktop of this machine: its workspaces, the window placement that
sends a window to one of them, and the indicators of the top bar.

## Language

**Workspace**:

A GNOME virtual desktop, always referred to by its name and never by its
position. The three workspaces are **Backstage** (top), **Main** (middle) and
**Spotify** (bottom).

_Avoid_: desktop, screen, virtual screen, workspace number

**Workspace map**:

The file `workspaces.json` that gives each **Workspace** name its index, counted
from 0 as `wmctrl` does, and lists the **Placement classes** with the
**Workspace** each one goes to. Today `backstage` is 0, `main` is 1 and
`spotify` is 2.

_Avoid_: workspace table, workspace config

**Main**:

The **Workspace** where the user works.

_Avoid_: default workspace, middle workspace, workspace 1

**Backstage**:

The **Workspace** where agents and automations open their windows, which the
user may visit at any time but rarely does.

_Avoid_: background, agents workspace, hidden workspace, top workspace

**Spotify**:

The **Workspace** that holds the Spotify window, kept apart as a side panel.

_Avoid_: media, side workspace, bottom workspace

**Placement class**:

A window class, the default one of a program or the one `--class` sets, that the
**Workspace map** lists under `classes`, so that GNOME sends the window to the
**Workspace** listed there when it creates it.

_Avoid_: workspace class, placement rule, ws class, workspace hint

**Mode**:

A setting with several values that the top bar shows as an icon, whose color and
shape follow the current value.

_Avoid_: status, toggle, indicator

**Top bar**:

The bar at the top of the GNOME screen, where `oroshi-topbar` shows each
**Mode**.

_Avoid_: status bar, panel, system tray

## Relationships

- A **Workspace map** names exactly three **Workspaces**, and each name has one
  index
- A **Placement class** goes to exactly one **Workspace**, and the match is an
  exact one
- A window whose class is not a **Placement class** stays where it opens
- A window with a **Placement class** lands on its **Workspace** without taking
  the focus
- `oroshi-topbar` shows zero or more **Modes** in the **Top bar**, and places
  windows by their **Placement class**

## Flagged ambiguities

- "workspace 2" meant the middle workspace for `workspace-switch`, counted from
  1, and the bottom one for `wmctrl`, counted from 0 — resolved: code and
  documentation use the **Workspace** name, and only the **Workspace map** holds
  an index, counted from 0.
- "background" described the top workspace — resolved: **Backstage** is a place
  the user can visit, not a hidden one.

## Example dialogue

> **Dev:** "Spotify ignores `--class`, so how does it reach its **Workspace**?"
> **Domain expert:** "Its default class `spotify.Spotify` is a **Placement
> class** in the **Workspace map**, and it goes to **Spotify**."
>
> **Dev:** "And the Chrome of real-web?" **Domain expert:** "It runs with
> `--class=oroshi-real-web`, which the **Workspace map** sends to **Backstage**.
> The user goes there only for a hand-over."
