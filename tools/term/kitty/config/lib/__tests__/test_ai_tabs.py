from unittest.mock import MagicMock

import lib.ai_tabs as ai_tabs
import pytest


# The tab of id tab_id has the given title and one window per windows_user_vars
# entry
def _make_boss(mocker, title, tab_id=7, windows_user_vars=({},)):
    tab = MagicMock()
    tab.effective_title = title
    tab.windows = [MagicMock(user_vars=user_vars) for user_vars in windows_user_vars]
    tab_manager = MagicMock()
    tab_manager.tab_for_id.side_effect = lambda id: tab if id == tab_id else None
    boss = MagicMock()
    boss.all_tab_managers = [tab_manager]
    mocker.patch("lib.ai_tabs.get_boss", return_value=boss)
    return tab


# --- parse_title ---


def test_parse_title_plain_has_a_display_name_and_no_kind():
    assert ai_tabs.parse_title("neovim") == ("neovim", None, None)


@pytest.mark.parametrize(
    "kind, identity",
    [
        ("sidequest", "oroshi/my-slug"),
        ("tangent", "abc/my-slug"),
        ("worker", "abc/my-slug"),
    ],
)
def test_parse_title_with_metadata_gives_name_kind_and_identity(kind, identity):
    title = f"my-slug▮{kind}:{identity}"
    assert ai_tabs.parse_title(title) == ("my-slug", kind, identity)


def test_parse_title_splits_on_the_first_separator():
    title = "a▮worker:abc/b▮c"
    assert ai_tabs.parse_title(title) == ("a", "worker", "abc/b▮c")


def test_parse_title_with_an_unknown_kind_keeps_the_display_name_only():
    assert ai_tabs.parse_title("name▮ghost:abc/slug") == ("name", None, None)


def test_parse_title_with_an_empty_display_name():
    assert ai_tabs.parse_title("▮worker:abc/slug") == ("", "worker", "abc/slug")


# --- build_title ---


def test_build_title_without_kind_is_the_display_name():
    assert ai_tabs.build_title("neovim") == "neovim"


def test_build_title_puts_the_metadata_after_the_separator():
    title = ai_tabs.build_title("fix-lint", "worker", "abc/fix-lint")
    assert title == "fix-lint▮worker:abc/fix-lint"


@pytest.mark.parametrize(
    "parts",
    [
        ("neovim", None, None),
        ("my-slug", "sidequest", "oroshi/my-slug"),
        ("my-slug", "tangent", "abc/my-slug"),
        ("my-slug", "worker", "abc/my-slug"),
    ],
)
def test_build_then_parse_returns_the_same_parts(parts):
    assert ai_tabs.parse_title(ai_tabs.build_title(*parts)) == parts


# --- kind_of ---


def test_kind_of_tangent(mocker):
    _make_boss(mocker, "slug▮tangent:abc/slug")
    assert ai_tabs.kind_of(7) == ("tangent", "abc/slug")


def test_kind_of_worker(mocker):
    _make_boss(mocker, "slug▮worker:abc/slug")
    assert ai_tabs.kind_of(7) == ("worker", "abc/slug")


def test_kind_of_sidequest_returns_the_identity(mocker):
    _make_boss(mocker, "my-slug▮sidequest:oroshi/my-slug")
    assert ai_tabs.kind_of(7) == ("sidequest", "oroshi/my-slug")


def test_kind_of_none_for_a_plain_title(mocker):
    _make_boss(mocker, "neovim")
    assert ai_tabs.kind_of(7) is None


def test_kind_of_none_when_the_tab_is_unknown(mocker):
    _make_boss(mocker, "slug▮tangent:abc/slug")
    assert ai_tabs.kind_of(99) is None


def test_kind_of_ignores_window_user_variables(mocker):
    _make_boss(mocker, "neovim", windows_user_vars=[{"worker": "abc/slug"}])
    assert ai_tabs.kind_of(7) is None


def test_kind_of_stays_the_same_after_the_first_window_closes(mocker):
    tab = _make_boss(
        mocker,
        "slug▮worker:abc/slug",
        windows_user_vars=[{"worker": "abc/slug"}, {}],
    )
    tab.windows = tab.windows[1:]
    assert ai_tabs.kind_of(7) == ("worker", "abc/slug")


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
