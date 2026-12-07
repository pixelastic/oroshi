from unittest.mock import MagicMock

import lib.ai_tabs as ai_tabs


def _make_boss(mocker, windows_user_vars, tab_id=7):
    tab = MagicMock()
    tab.windows = [MagicMock(user_vars=user_vars) for user_vars in windows_user_vars]
    tab_manager = MagicMock()
    tab_manager.tab_for_id.side_effect = lambda id: tab if id == tab_id else None
    boss = MagicMock()
    boss.all_tab_managers = [tab_manager]
    mocker.patch("lib.ai_tabs.get_boss", return_value=boss)


# --- kind_of ---


def test_kind_of_tangent(mocker):
    _make_boss(mocker, [{"tangent": "1"}])
    assert ai_tabs.kind_of(7) == ("tangent", "1")


def test_kind_of_worker(mocker):
    _make_boss(mocker, [{"worker": "1"}])
    assert ai_tabs.kind_of(7) == ("worker", "1")


def test_kind_of_sidequest_returns_the_variable_value(mocker):
    _make_boss(mocker, [{"sidequest": "oroshi/my-slug"}])
    assert ai_tabs.kind_of(7) == ("sidequest", "oroshi/my-slug")


def test_kind_of_finds_the_variable_on_any_window(mocker):
    _make_boss(mocker, [{}, {"other": "1"}, {"worker": "1"}])
    assert ai_tabs.kind_of(7) == ("worker", "1")


def test_kind_of_none_when_no_window_has_a_kind_variable(mocker):
    _make_boss(mocker, [{}, {"other": "1"}])
    assert ai_tabs.kind_of(7) is None


def test_kind_of_none_when_the_tab_is_unknown(mocker):
    _make_boss(mocker, [{"tangent": "1"}])
    assert ai_tabs.kind_of(99) is None


# --- badge_colors ---


def test_badge_colors_active_uses_foreground_on_badge():
    assert ai_tabs.badge_colors("sidequest", True) == (
        "claude-sidequest-badge-foreground",
        "claude-sidequest-badge",
    )


def test_badge_colors_inactive_uses_badge_on_dark_background():
    assert ai_tabs.badge_colors("sidequest", False) == (
        "claude-sidequest-badge",
        "claude-sidequest-badge-inactive",
    )


def test_badge_colors_tangent_active():
    assert ai_tabs.badge_colors("tangent", True) == (
        "claude-spinoff-tangent-badge-foreground",
        "claude-spinoff-tangent-badge",
    )


def test_badge_colors_worker_inactive():
    assert ai_tabs.badge_colors("worker", False) == (
        "claude-spinoff-worker-badge",
        "claude-spinoff-worker-badge-inactive",
    )


# --- icon_source ---


def test_icon_source_of_tangent_and_worker_is_their_icon_key():
    assert ai_tabs.icon_source("tangent") == "claude.spinoff.tangent"
    assert ai_tabs.icon_source("worker") == "claude.spinoff.worker"


def test_icon_source_of_sidequest_is_the_project():
    assert ai_tabs.icon_source("sidequest") == "project"
