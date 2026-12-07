from kitty.boss import get_boss

# AI tab kinds, keyed by the user variable their start script sets on the window.
# "icon" is a dotted path in icons.json, or "project" for the icon of the project
# named in the variable value. "badge", "badgeForeground" and "badgeInactive" are
# keys of colors.json
_KINDS = {
    "tangent": {
        "icon": "claude.spinoff.tangent",
        "badge": "claude-spinoff-tangent-badge",
        "badgeForeground": "claude-spinoff-tangent-badge-foreground",
        "badgeInactive": "claude-spinoff-tangent-badge-inactive",
    },
    "worker": {
        "icon": "claude.spinoff.worker",
        "badge": "claude-spinoff-worker-badge",
        "badgeForeground": "claude-spinoff-worker-badge-foreground",
        "badgeInactive": "claude-spinoff-worker-badge-inactive",
    },
    "sidequest": {
        "icon": "project",
        "badge": "claude-sidequest-badge",
        "badgeForeground": "claude-sidequest-badge-foreground",
        "badgeInactive": "claude-sidequest-badge-inactive",
    },
}


# Find the AI kind of a window as a (kind, user variable value) tuple, or None
def _kind_of_window(window):
    for kind in _KINDS:
        if kind in window.user_vars:
            return kind, window.user_vars[kind]
    return None


# Find the AI kind of a tab as a (kind, user variable value) tuple, or None. The
# start scripts set the user variable on the window they launch, so renaming the
# tab does not change the answer
def kind_of(tab_id):
    for tab_manager in get_boss().all_tab_managers:
        tab = tab_manager.tab_for_id(tab_id)
        if tab is None:
            continue
        kinds = (_kind_of_window(window) for window in tab.windows)
        return next((kind for kind in kinds if kind), None)
    return None


# Source of the icon of a kind: a dotted path in icons.json, or "project"
def icon_source(kind):
    return _KINDS[kind]["icon"]


# Theme color names of a kind as a (foreground, background) tuple: full badge
# colors when active, dark background with badge-colored text when inactive
def badge_colors(kind, isActive):
    entry = _KINDS[kind]
    if isActive:
        return entry["badgeForeground"], entry["badge"]
    return entry["badge"], entry["badgeInactive"]
