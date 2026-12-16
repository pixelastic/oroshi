from functools import reduce

from kitty.tab_bar import DrawData, TabBarData, as_rgb

from lib import ai_tabs, files, projects
from lib.helper import ansi_to_kitty
from lib.state import tabState

_ICONS_PATH = "/home/tim/.oroshi/tools/term/zsh/config/theming/dist/icons.json"
_COLORS_PATH = "/home/tim/.oroshi/tools/term/zsh/config/theming/dist/colors.json"
_icons = {}
_colors = {}


def init():
    global _icons, _colors
    _icons = files.read_json(_ICONS_PATH)
    _colors = files.read_json(_COLORS_PATH)


# Glyph of an icon written as a dotted path (claude.spinoff.subagent)
def resolve_icon(path):
    return reduce(lambda node, key: node[key], path.split("."), _icons)


# Kitty RGB value of a named theme color, from its hex
def theme_color(name):
    return as_rgb(int(_colors[name]["hex"].lstrip("#"), 16))


# Icon of an AI tab: the icon of its kind, or for a sidequest the icon of the
# project named in its identity ("project/slug"), empty if unknown
def ai_tab_icon(kind, identity):
    iconSource = ai_tabs.icon_source(kind)
    if iconSource != "project":
        return resolve_icon(iconSource)
    return projects.get(identity.partition("/")[0]).get("icon", "")


# Parses raw data about the tab, as returned by kitty, into a flat object
def build_tab_data(tab: TabBarData, draw_data: DrawData):
    # Quick fail if no tab
    if not tab:
        return {}

    # Default values
    defaultBg = as_rgb(int(draw_data.default_bg))

    # Find info from tab as passed by Kitty
    name, _, _ = ai_tabs.parse_title(tab.title)
    id = tab.tab_id
    isFullscreen = tab.layout_name == "stack"
    isActive = tab.is_active

    # Find info from the list of projects if one matches the same name
    projectData = projects.get(name)
    icon = projectData.get("icon", "")

    # Check notification state from tabState (populated once per render cycle)
    isNotification = str(id) in tabState["notificationIds"]

    # An AI tab (tangent, worker, sidequest) shows the icon of its kind in place
    # of a project icon. A sidequest shows the icon of the project in its identity
    aiTab = ai_tabs.kind_of(id)
    if aiTab:
        icon = ai_tab_icon(*aiTab)

    # Build the title with icon, name, and fullscreen suffix
    title = f" {icon}{name} "
    if isFullscreen:
        title = f"{title}{resolve_icon('kitty.tab-fullscreen')}"

    # Notification marker drawn separately with its own color
    notificationMarker = ""
    if isNotification:
        notificationMarker = resolve_icon("kitty.tab-marker-notification")

    tabData = {
        "id": id,
        "name": name,
        "title": title,
        "notificationMarker": notificationMarker,
        "isFullscreen": isFullscreen,
        "icon": icon,
        "isActive": isActive,
        "defaultBg": defaultBg,
        "separatorBg": defaultBg,
    }

    if isActive:
        # Active tab, use project colors if defined
        defaultActiveFg = as_rgb(int(draw_data.active_fg))
        defaultActiveBg = as_rgb(int(draw_data.active_bg))

        tabData["fg"] = projectData.get("fg", defaultActiveFg)
        tabData["bg"] = projectData.get("bg", defaultActiveBg)
    else:
        # Inactive tab, use inactive colors
        defaultInactiveFg = as_rgb(int(draw_data.inactive_fg))
        defaultInactiveBg = as_rgb(int(draw_data.inactive_bg))

        tabData["bg"] = projectData.get("bgInactive", defaultInactiveBg)
        tabData["fg"] = projectData.get("bg", defaultInactiveFg)

    # AI tabs follow the project logic: full badge colors when active, dark
    # background with badge-colored text when inactive
    if aiTab:
        fgName, bgName = ai_tabs.badge_colors(aiTab[0], isActive)
        tabData["fg"] = theme_color(fgName)
        tabData["bg"] = theme_color(bgName)

    # Notification marker is orange, which vanishes on the orange background of
    # an active sidequest tab: it takes the text color of the tab there
    if isNotification:
        tabData["markerFg"] = ansi_to_kitty(_colors["ai-default"]["ansi"])
        if isActive and aiTab and aiTab[0] == "sidequest":
            tabData["markerFg"] = tabData["fg"]

    # Separator color is the same as background color
    tabData["separatorFg"] = tabData["bg"]

    return tabData
