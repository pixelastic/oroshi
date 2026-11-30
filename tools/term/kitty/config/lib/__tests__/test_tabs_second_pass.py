from unittest.mock import MagicMock

import pytest
from lib.state import tabState
from lib.tabs_second_pass import draw_tab_item, second_pass


@pytest.fixture(autouse=True)
def reset_state():
    tabState["manifest"] = {}
    tabState["allTabIds"] = []
    tabState["displayedTabIds"] = []
    tabState["notificationIds"] = set()
    tabState["activeTabId"] = None
    yield


class _TrackingCursor:
    """Cursor that records (name, value) attribute assignments in order."""

    def __init__(self):
        object.__setattr__(self, "_assignments", [])
        object.__setattr__(self, "x", 0)

    def __setattr__(self, name, value):
        self._assignments.append((name, value))
        object.__setattr__(self, name, value)


def _make_screen_tracking():
    screen = MagicMock()
    screen.cursor = _TrackingCursor()
    return screen


def _make_tab_data():
    return {
        "fg": 0x112233,
        "bg": 0x445566,
        "title": "my-tab",
        "tangentMarker": "",
        "notificationMarker": "",
        "separatorBg": 0x778899,
        "separatorFg": 0xAABBCC,
        "id": 1,
    }


def _make_tab(tab_id=1):
    tab = MagicMock()
    tab.tab_id = tab_id
    return tab


def _call_second_pass(tab_id=1, is_last=False, screen=None):
    if screen is None:
        screen = MagicMock()
    tabState["manifest"].setdefault(tab_id, _make_tab_data())
    tab = _make_tab(tab_id)
    return second_pass(MagicMock(), screen, tab, 0, 10, 1, is_last, MagicMock()), screen


# --- draw_tab_item ---


def test_draw_tab_item_sets_fg():
    screen = _make_screen_tracking()
    tab_data = _make_tab_data()
    draw_tab_item(tab_data, screen)
    assert ("fg", tab_data["fg"]) in screen.cursor._assignments


def test_draw_tab_item_sets_bg():
    screen = _make_screen_tracking()
    tab_data = _make_tab_data()
    draw_tab_item(tab_data, screen)
    assert ("bg", tab_data["bg"]) in screen.cursor._assignments


def test_draw_tab_item_draws_title():
    screen = _make_screen_tracking()
    tab_data = _make_tab_data()
    draw_tab_item(tab_data, screen)
    screen.draw.assert_any_call(tab_data["title"])


def test_draw_tab_item_sets_separator_bg():
    screen = _make_screen_tracking()
    tab_data = _make_tab_data()
    draw_tab_item(tab_data, screen)
    assert ("bg", tab_data["separatorBg"]) in screen.cursor._assignments


def test_draw_tab_item_sets_separator_fg():
    screen = _make_screen_tracking()
    tab_data = _make_tab_data()
    draw_tab_item(tab_data, screen)
    assert ("fg", tab_data["separatorFg"]) in screen.cursor._assignments


def test_draw_tab_item_draws_separator_glyph():
    screen = _make_screen_tracking()
    tab_data = _make_tab_data()
    draw_tab_item(tab_data, screen)
    assert screen.draw.call_count == 2


# --- second_pass — display filter ---


def test_displayed_tab_calls_draw_tab_item(mocker):
    tab_id = 1
    tabState["displayedTabIds"] = [tab_id]
    mock_draw = mocker.patch("lib.tabs_second_pass.draw_tab_item")

    _call_second_pass(tab_id=tab_id)

    mock_draw.assert_called_once()


def test_non_displayed_tab_skips_draw_tab_item(mocker):
    tab_id = 1
    tabState["displayedTabIds"] = []
    mock_draw = mocker.patch("lib.tabs_second_pass.draw_tab_item")

    _call_second_pass(tab_id=tab_id)

    mock_draw.assert_not_called()


# --- second_pass — return value ---


def test_returns_screen_cursor_x(mocker):
    mocker.patch("lib.tabs_second_pass.draw_tab_item")
    screen = MagicMock()
    screen.cursor.x = 42

    result, _ = _call_second_pass(screen=screen)

    assert result == 42


# --- draw_tab_item — tangent marker ---


def test_draw_tab_item_draws_tangent_marker_before_title(mocker):
    mocker.patch(
        "lib.tabs_second_pass.tab_data._colors", {"tangent-open": {"ansi": 45}}
    )
    mocker.patch("lib.tabs_second_pass.ansi_to_kitty", return_value=0xD69E2E)
    screen = _make_screen_tracking()
    tab_item = _make_tab_data()
    tab_item["title"] = " my-tab "
    tab_item["tangentMarker"] = "T "
    draw_tab_item(tab_item, screen)
    drawn = [call.args[0] for call in screen.draw.call_args_list]
    assert drawn[:3] == [" ", "T ", "my-tab "]


def test_draw_tab_item_colors_tangent_marker_then_restores_fg(mocker):
    mocker.patch(
        "lib.tabs_second_pass.tab_data._colors", {"tangent-open": {"ansi": 45}}
    )
    mocker.patch("lib.tabs_second_pass.ansi_to_kitty", return_value=0xD69E2E)
    screen = _make_screen_tracking()
    tab_item = _make_tab_data()
    tab_item["title"] = " my-tab "
    tab_item["tangentMarker"] = "T "
    draw_tab_item(tab_item, screen)
    fgs = [value for name, value in screen.cursor._assignments if name == "fg"]
    assert fgs[:3] == [tab_item["fg"], 0xD69E2E, tab_item["fg"]]
