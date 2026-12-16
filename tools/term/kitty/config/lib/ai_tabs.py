from kitty.boss import get_boss

# AI tab kinds, keyed by the kind written in the tab title metadata. "icon" is a
# dotted path in icons.json, or "project" for the icon of the project named in
# the identity. "badge", "badgeForeground" and "badgeInactive" are keys of
# colors.json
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


# Separator between the display name and the metadata of a tab title:
# <displayName>▮<kind>:<id>/<slug>
_SEPARATOR = "▮"


# Split a tab title into a (display name, kind, identity) tuple. The title splits
# on its first separator. Kind and identity are None for a plain title, and for a
# title whose metadata does not name a known kind
def parse_title(title):
    displayName, separator, metadata = title.partition(_SEPARATOR)
    kind, colon, identity = metadata.partition(":")
    if not separator or not colon or kind not in _KINDS:
        return displayName, None, None
    return displayName, kind, identity


# Build a tab title from a display name, and optionally a kind and an identity
def build_title(displayName, kind=None, identity=None):
    if kind is None:
        return displayName
    return f"{displayName}{_SEPARATOR}{kind}:{identity}"


# Find the AI kind of a tab as a (kind, identity) tuple, or None. The kind comes
# from the title of the tab, so it stays when the first window of the tab closes
def kind_of(tab_id):
    for tab_manager in get_boss().all_tab_managers:
        tab = tab_manager.tab_for_id(tab_id)
        if tab is None:
            continue
        _, kind, identity = parse_title(tab.effective_title)
        return (kind, identity) if kind else None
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
