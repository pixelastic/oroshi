from unittest.mock import MagicMock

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
    tab_data._icons = {"kitty-tab-fullscreen": "F "}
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
    tab_data._icons = {"kitty-tab-marker-notification": "! "}
    tabState["notificationIds"] = {"1"}
    result = tab_data.build_tab_data(_make_tab(tab_id=1, title="neovim"), _make_draw())
    assert result["title"] == " neovim "
    assert result["notificationMarker"] == "! "


def test_title_appends_fullscreen_icon_with_trailing_space(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {"kitty-tab-fullscreen": "F "}
    result = tab_data.build_tab_data(
        _make_tab(title="neovim", layout_name="stack"), _make_draw()
    )
    assert result["title"] == " neovim F "


def test_title_fullscreen_icon_before_notification_marker(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {
        "kitty-tab-marker-notification": "! ",
        "kitty-tab-fullscreen": "F ",
    }
    tabState["notificationIds"] = {"1"}
    result = tab_data.build_tab_data(
        _make_tab(tab_id=1, title="neovim", layout_name="stack"), _make_draw()
    )
    assert result["title"] == " neovim F "
    assert result["notificationMarker"] == "! "


def test_no_notification_marker_when_tab_not_in_notificationIds(mocker):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    tab_data._icons = {"kitty-tab-marker-notification": "! "}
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


# --- is_tangent / tangentMarker ---


def _make_boss(mocker, windows_user_vars, tab_id=7):
    tab = MagicMock()
    tab.windows = [MagicMock(user_vars=user_vars) for user_vars in windows_user_vars]
    tab_manager = MagicMock()
    tab_manager.tab_for_id.side_effect = lambda id: tab if id == tab_id else None
    boss = MagicMock()
    boss.all_tab_managers = [tab_manager]
    mocker.patch("lib.tab_data.get_boss", return_value=boss)


def test_is_tangent_true_when_a_window_has_the_tangent_variable(mocker):
    _make_boss(mocker, [{"tangent": "1"}])
    assert tab_data.is_tangent(7) is True


def test_is_tangent_false_when_no_window_has_the_tangent_variable(mocker):
    _make_boss(mocker, [{}, {"other": "1"}])
    assert tab_data.is_tangent(7) is False


def test_is_tangent_false_when_the_tab_is_unknown(mocker):
    _make_boss(mocker, [{"tangent": "1"}])
    assert tab_data.is_tangent(99) is False


def _build_tangent_tab(mocker, isTangent, isActive=True):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    mocker.patch("lib.tab_data.is_tangent", return_value=isTangent)
    tab_data._icons = {"claude-tangent": "T "}
    tab_data._colors = {
        "claude-tangent-badge": {"hex": "#f6e05e"},
        "claude-tangent-badge-foreground": {"hex": "#422006"},
        "claude-tangent-badge-inactive": {"hex": "#1a1a0f"},
    }
    return tab_data.build_tab_data(_make_tab(is_active=isActive), _make_draw())


def test_build_tab_data_tangent_title_has_icon_and_slug(mocker):
    result = _build_tangent_tab(mocker, True)
    assert result["title"] == f" T {result['name']} "


def test_build_tab_data_active_tangent_uses_badge_colors(mocker):
    result = _build_tangent_tab(mocker, True, isActive=True)
    assert (result["bg"], result["fg"]) == (0xF6E05E, 0x422006)


def test_build_tab_data_inactive_tangent_uses_dim_colors(mocker):
    result = _build_tangent_tab(mocker, True, isActive=False)
    assert (result["bg"], result["fg"]) == (0x1A1A0F, 0xF6E05E)


def test_build_tab_data_non_tangent_keeps_its_title(mocker):
    result = _build_tangent_tab(mocker, False)
    assert result["title"] == f" {result['name']} "


# --- is_worker ---


def test_is_worker_true_when_a_window_has_the_worker_variable(mocker):
    _make_boss(mocker, [{"worker": "1"}])
    assert tab_data.is_worker(7) is True


def test_is_worker_false_when_a_tangent_window_has_no_worker_variable(mocker):
    _make_boss(mocker, [{"tangent": "1"}])
    assert tab_data.is_worker(7) is False


def _build_worker_tab(mocker, isWorker, isActive=True):
    mocker.patch("lib.tab_data.as_rgb", side_effect=lambda x: x)
    mocker.patch("lib.tab_data.projects.get", return_value={})
    mocker.patch("lib.tab_data.is_tangent", return_value=False)
    mocker.patch("lib.tab_data.is_worker", return_value=isWorker)
    tab_data._icons = {"claude-worker": "W "}
    tab_data._colors = {
        "claude-worker-badge": {"hex": "#48bb78"},
        "claude-worker-badge-foreground": {"hex": "#052e16"},
        "claude-worker-badge-inactive": {"hex": "#0f1a0f"},
    }
    return tab_data.build_tab_data(_make_tab(is_active=isActive), _make_draw())


def test_build_tab_data_worker_title_has_icon_and_slug(mocker):
    result = _build_worker_tab(mocker, True)
    assert result["title"] == f" W {result['name']} "


def test_build_tab_data_active_worker_uses_badge_colors(mocker):
    result = _build_worker_tab(mocker, True, isActive=True)
    assert (result["bg"], result["fg"]) == (0x48BB78, 0x052E16)


def test_build_tab_data_inactive_worker_uses_dim_colors(mocker):
    result = _build_worker_tab(mocker, True, isActive=False)
    assert (result["bg"], result["fg"]) == (0x0F1A0F, 0x48BB78)


def test_build_tab_data_non_worker_keeps_its_title(mocker):
    result = _build_worker_tab(mocker, False)
    assert result["title"] == f" {result['name']} "
