from unittest.mock import MagicMock

import lib.ai_tabs as ai_tabs
import lib.tab_data as tab_data
import pytest
from lib.state import tabState


@pytest.fixture(autouse=True)
def reset_state():
    tab_data._icons = {}
    tab_data._colors = {}
    tabState["notificationIds"] = set()
    yield


def test_init_loads_icons(mocker):
    mocker.patch(
        "lib.tab_data.files.read_json",
        side_effect=[
            {"kitty-tab-marker-notification": "!", "kitty-tab-fullscreen": "F"},
            {"ai-default": {"ansi": 146}},
        ],
    )
    tab_data.init()
    assert tab_data._icons == {
        "kitty-tab-marker-notification": "!",
        "kitty-tab-fullscreen": "F",
    }


def test_init_overwrites_on_second_call(mocker):
    mocker.patch(
        "lib.tab_data.files.read_json",
        side_effect=[
            {"kitty-tab-marker-notification": "!"},
            {"ai-default": {"ansi": 146}},
            {"kitty-tab-fullscreen": "F"},
            {"ai-default": {"ansi": 146}},
        ],
    )
    tab_data.init()
    tab_data.init()
    assert tab_data._icons == {"kitty-tab-fullscreen": "F"}


def test_no_io_at_import_time():
    # _icons is empty before init() is called — no file read at import time
    assert tab_data._icons == {}


# --- helpers ---


def _make_tab(tab_id=1, title="mytab", is_active=True, layout_name="tall"):
    tab = MagicMock()
    tab.tab_id = tab_id
    tab.title = title
    tab.is_active = is_active
    tab.layout_name = layout_name
    return tab


def _make_draw(
    default_bg=100, active_fg=200, active_bg=300, inactive_fg=400, inactive_bg=500
):
    draw = MagicMock()
    draw.default_bg = default_bg
    draw.active_fg = active_fg
    draw.active_bg = active_bg
    draw.inactive_fg = inactive_fg
    draw.inactive_bg = inactive_bg
    return draw


# --- build_tab_data: guard ---


def test_build_tab_data_returns_empty_when_tab_falsy():
    assert tab_data.build_tab_data(None, _make_draw()) == {}


# --- build_tab_data: basic fields ---


def test_build_tab_data_id(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(tab_id=42), _make_draw())
    assert result["id"] == 42


def test_build_tab_data_name(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(title="neovim"), _make_draw())
    assert result["name"] == "neovim"


def test_build_tab_data_is_active(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(is_active=False), _make_draw())
    assert result["isActive"] is False


def test_build_tab_data_is_fullscreen_when_stack(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {"kitty": {"tab-fullscreen": "F "}}
    result = tab_data.build_tab_data(_make_tab(layout_name="stack"), _make_draw())
    assert result["isFullscreen"] is True


def test_build_tab_data_not_fullscreen_otherwise(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(layout_name="tall"), _make_draw())
    assert result["isFullscreen"] is False


def test_build_tab_data_default_bg(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(), _make_draw(default_bg=999))
    assert result["defaultBg"] == 999


def test_build_tab_data_separator_bg_from_default_bg(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(), _make_draw(default_bg=999))
    assert result["separatorBg"] == 999


# --- build_tab_data: title construction ---


def test_title_with_project_icon(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={"icon": ">"})
    result = tab_data.build_tab_data(_make_tab(title="neovim"), _make_draw())
    assert result["title"] == " >neovim "


def test_title_without_project_icon(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(title="neovim"), _make_draw())
    assert result["title"] == " neovim "


def test_notification_marker_uses_notification_icon_key(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {"kitty": {"tab-marker-notification": "! "}}
    tabState["notificationIds"] = {"1"}
    tab_data._colors = {"ai-default": {"ansi": 146}}
    mocker.patch("lib.tab_data.ansi_to_kitty", return_value=1)
    result = tab_data.build_tab_data(_make_tab(tab_id=1, title="neovim"), _make_draw())
    assert result["title"] == " neovim "
    assert result["notificationMarker"] == "! "


def test_title_appends_fullscreen_icon_with_trailing_space(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {"kitty": {"tab-fullscreen": "F "}}
    result = tab_data.build_tab_data(
        _make_tab(title="neovim", layout_name="stack"), _make_draw()
    )
    assert result["title"] == " neovim F "


def test_title_fullscreen_icon_before_notification_marker(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {
        "kitty": {"tab-marker-notification": "! ", "tab-fullscreen": "F "}
    }
    tabState["notificationIds"] = {"1"}
    tab_data._colors = {"ai-default": {"ansi": 146}}
    mocker.patch("lib.tab_data.ansi_to_kitty", return_value=1)
    result = tab_data.build_tab_data(
        _make_tab(tab_id=1, title="neovim", layout_name="stack"), _make_draw()
    )
    assert result["title"] == " neovim F "
    assert result["notificationMarker"] == "! "


def test_no_notification_marker_when_tab_not_in_notificationIds(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {"kitty": {"tab-marker-notification": "! "}}
    tabState["notificationIds"] = set()
    result = tab_data.build_tab_data(_make_tab(tab_id=1, title="neovim"), _make_draw())
    assert result["notificationMarker"] == ""


# --- build_tab_data: active tab colors ---


def test_active_fg_from_project(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={"fg": "red"})
    result = tab_data.build_tab_data(_make_tab(is_active=True), _make_draw())
    assert result["fg"] == "red"


def test_active_fg_fallback_to_draw_data(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(
        _make_tab(is_active=True), _make_draw(active_fg=200)
    )
    assert result["fg"] == 200


def test_active_bg_from_project(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={"bg": "blue"})
    result = tab_data.build_tab_data(_make_tab(is_active=True), _make_draw())
    assert result["bg"] == "blue"


def test_active_bg_fallback_to_draw_data(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(
        _make_tab(is_active=True), _make_draw(active_bg=300)
    )
    assert result["bg"] == 300


# --- build_tab_data: inactive tab colors ---


def test_inactive_bg_from_project(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={"bgInactive": "gray"})
    result = tab_data.build_tab_data(_make_tab(is_active=False), _make_draw())
    assert result["bg"] == "gray"


def test_inactive_bg_fallback_to_draw_data(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(
        _make_tab(is_active=False), _make_draw(inactive_bg=500)
    )
    assert result["bg"] == 500


def test_inactive_fg_from_project_bg(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={"bg": "blue"})
    result = tab_data.build_tab_data(_make_tab(is_active=False), _make_draw())
    assert result["fg"] == "blue"


def test_inactive_fg_fallback_to_draw_data(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(
        _make_tab(is_active=False), _make_draw(inactive_fg=400)
    )
    assert result["fg"] == 400


# --- build_tab_data: separator ---


def test_separator_fg_equals_bg(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(
        _make_tab(is_active=True), _make_draw(active_bg=300)
    )
    assert result["separatorFg"] == result["bg"]


def test_separator_bg_equals_default_bg(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    result = tab_data.build_tab_data(_make_tab(), _make_draw(default_bg=100))
    assert result["separatorBg"] == 100


# --- build_tab_data: AI tabs ---

_ICONS = {
    "claude": {"spinoff": {"tangent": "T ", "worker": "W "}},
    "kitty": {"tab-marker-notification": "! "},
}
_COLORS = {
    "claude-spinoff-tangent-badge": {"hex": "#f6e05e"},
    "claude-spinoff-tangent-badge-foreground": {"hex": "#422006"},
    "claude-spinoff-tangent-badge-inactive": {"hex": "#1a1a0f"},
    "claude-spinoff-worker-badge": {"hex": "#48bb78"},
    "claude-spinoff-worker-badge-foreground": {"hex": "#052e16"},
    "claude-spinoff-worker-badge-inactive": {"hex": "#0f1a0f"},
    "claude-sidequest-badge": {"hex": "#f76707"},
    "claude-sidequest-badge-foreground": {"hex": "#fff4e6"},
    "claude-sidequest-badge-inactive": {"hex": "#2b1100"},
    "ai-default": {"ansi": 146},
}
_PROJECTS = {"oroshi": {"icon": "O "}}
_TITLES = {
    "tangent": "my-slug▮tangent:abc/my-slug",
    "worker": "my-slug▮worker:abc/my-slug",
    "sidequest": "my-slug▮sidequest:oroshi/my-slug",
    "ghost": "my-slug▮sidequest:ghost/my-slug",
}


# Kind and identity of the tab, as kind_of reads them from the title
def _kind_of_title(title):
    _, kind, identity = ai_tabs.parse_title(title)
    return (kind, identity) if kind else None


def _build_ai_tab(mocker, title, isActive=True):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch(
        "lib.tab_data.projects.get", side_effect=lambda name: _PROJECTS.get(name, {})
    )
    mocker.patch(
        "lib.tab_data.ai_tabs.kind_of",
        return_value=_kind_of_title(title),
    )
    tab_data._icons = _ICONS
    tab_data._colors = _COLORS
    return tab_data.build_tab_data(
        _make_tab(title=title, is_active=isActive), _make_draw()
    )


def test_tangent_title_has_icon_and_slug(mocker):
    result = _build_ai_tab(mocker, _TITLES["tangent"])
    assert result["title"] == " T my-slug "


def test_active_tangent_uses_badge_colors(mocker):
    result = _build_ai_tab(mocker, _TITLES["tangent"], isActive=True)
    assert (result["bg"], result["fg"]) == (0xF6E05E, 0x422006)


def test_inactive_tangent_uses_dim_colors(mocker):
    result = _build_ai_tab(mocker, _TITLES["tangent"], isActive=False)
    assert (result["bg"], result["fg"]) == (0x1A1A0F, 0xF6E05E)


def test_worker_title_has_icon_and_slug(mocker):
    result = _build_ai_tab(mocker, _TITLES["worker"])
    assert result["title"] == " W my-slug "


def test_active_worker_uses_badge_colors(mocker):
    result = _build_ai_tab(mocker, _TITLES["worker"], isActive=True)
    assert (result["bg"], result["fg"]) == (0x48BB78, 0x052E16)


def test_inactive_worker_uses_dim_colors(mocker):
    result = _build_ai_tab(mocker, _TITLES["worker"], isActive=False)
    assert (result["bg"], result["fg"]) == (0x0F1A0F, 0x48BB78)


def test_sidequest_title_has_project_icon_and_slug(mocker):
    result = _build_ai_tab(mocker, _TITLES["sidequest"])
    assert result["title"] == " O my-slug "


def test_active_sidequest_uses_badge_colors(mocker):
    result = _build_ai_tab(mocker, _TITLES["sidequest"], isActive=True)
    assert (result["bg"], result["fg"]) == (0xF76707, 0xFFF4E6)


def test_inactive_sidequest_uses_dark_orange_background(mocker):
    result = _build_ai_tab(mocker, _TITLES["sidequest"], isActive=False)
    assert (result["bg"], result["fg"]) == (0x2B1100, 0xF76707)


def test_sidequest_of_unknown_project_has_no_icon_but_orange_colors(mocker):
    result = _build_ai_tab(mocker, _TITLES["ghost"], isActive=True)
    assert result["title"] == " my-slug "
    assert (result["bg"], result["fg"]) == (0xF76707, 0xFFF4E6)


def test_tab_without_ai_kind_keeps_its_title(mocker):
    result = _build_ai_tab(mocker, "my-slug")
    assert result["title"] == " my-slug "


def test_marked_tab_name_is_the_display_name_without_metadata(mocker):
    result = _build_ai_tab(mocker, _TITLES["worker"])
    assert result["name"] == "my-slug"
    assert "▮" not in result["title"]


def test_plain_tab_looks_up_its_project_by_display_name(mocker):
    result = _build_ai_tab(mocker, "oroshi")
    assert result["icon"] == "O "
    assert result["title"] == " O oroshi "


def test_marked_tab_does_not_look_up_a_project_by_the_whole_title(mocker):
    get = mocker.patch("lib.tab_data.projects.get", return_value={})
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.ai_tabs.kind_of", return_value=("worker", "abc/oroshi"))
    tab_data._icons = _ICONS
    tab_data._colors = _COLORS
    tab_data.build_tab_data(_make_tab(title="oroshi▮worker:abc/oroshi"), _make_draw())
    get.assert_called_with("oroshi")


# --- build_tab_data: notification marker color ---


def _build_marker_tab(mocker, title, isActive):
    mocker.patch("lib.tab_data.ansi_to_kitty", side_effect=lambda n: n * 10)
    tabState["notificationIds"] = {"1"}
    return _build_ai_tab(mocker, title, isActive=isActive)


def test_marker_fg_is_tab_fg_on_active_sidequest(mocker):
    result = _build_marker_tab(mocker, _TITLES["sidequest"], True)
    assert result["markerFg"] == 0xFFF4E6


def test_marker_fg_is_ai_default_on_inactive_sidequest(mocker):
    result = _build_marker_tab(mocker, _TITLES["sidequest"], False)
    assert result["markerFg"] == 1460


def test_marker_fg_is_ai_default_on_active_non_sidequest(mocker):
    result = _build_marker_tab(mocker, _TITLES["tangent"], True)
    assert result["markerFg"] == 1460


# --- resolve_icon ---


def test_resolve_icon_resolves_a_dotted_path():
    tab_data._icons = {"claude": {"threshold": {"cost": "$"}}, "badge": "B"}
    assert tab_data.resolve_icon("claude.threshold.cost") == "$"
    assert tab_data.resolve_icon("badge") == "B"
