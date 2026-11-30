from kitty.fast_data_types import Screen
from kitty.tab_bar import DrawData, ExtraData, TabBarData

from lib import tab_data
from lib.helper import ansi_to_kitty
from lib.state import tabState


# Second pass:
# This method will be called on each tab in sequence, after first_pass has been
# called on them.
# We will read the metadata gathered in first_pass, and draw the tabs accordingly.
def second_pass(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_title_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    tab_id = tab.tab_id
    tab_item = tabState["manifest"][tab_id]

    # Display only if we have enough room
    if tab_id in tabState["displayedTabIds"]:
        draw_tab_item(tab_item, screen)

    return screen.cursor.x


# Draw a tab
def draw_tab_item(tab_item, screen):
    # Draw tab
    screen.cursor.fg = tab_item["fg"]
    screen.cursor.bg = tab_item["bg"]

    # Draw tangent marker in its open color, in place of the title leading space
    title = tab_item["title"]
    if tab_item["tangentMarker"]:
        screen.draw(" ")
        screen.cursor.fg = ansi_to_kitty(tab_data._colors["tangent-open"]["ansi"])
        screen.draw(tab_item["tangentMarker"])
        screen.cursor.fg = tab_item["fg"]
        title = title[1:]
    screen.draw(title)

    # Draw notification marker in ai color
    if tab_item["notificationMarker"]:
        screen.cursor.fg = ansi_to_kitty(tab_data._colors["ai-default"]["ansi"])
        screen.draw(tab_item["notificationMarker"])

    # Draw separator
    screen.cursor.bg = tab_item["separatorBg"]
    screen.cursor.fg = tab_item["separatorFg"]
    screen.draw("")
