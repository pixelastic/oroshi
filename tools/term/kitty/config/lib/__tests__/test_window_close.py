from unittest.mock import MagicMock

import pytest
from lib import window_close
from lib.ai_tabs import build_title

OS_WINDOW_ID = 7


def _window(title="plain", tab_length=1, os_window_id=OS_WINDOW_ID):
    tab = MagicMock()
    tab.os_window_id = os_window_id
    tab.effective_title = title
    tab.__len__.return_value = tab_length
    window = MagicMock()
    window.tabref.return_value = tab
    return window


def _boss(shutting_down=False, os_window_ids=(OS_WINDOW_ID,)):
    boss = MagicMock()
    boss.shutting_down = shutting_down
    boss.os_window_map = {os_window_id: MagicMock() for os_window_id in os_window_ids}
    return boss


@pytest.fixture
def popen(mocker):
    return mocker.patch.object(window_close.subprocess, "Popen")


def test_ends_a_tangent_when_its_last_window_closes(popen):
    title = build_title("naming", "tangent", "main-1/naming")
    window_close.on_close(_boss(), _window(title))
    popen.assert_called_once_with(
        ["bin-zsh", "tangent-on-close-window", "main-1/naming"]
    )


def test_ends_a_worker_when_its_last_window_closes(popen):
    title = build_title("cache", "worker", "main-1/cache")
    window_close.on_close(_boss(), _window(title))
    popen.assert_called_once_with(["bin-zsh", "worker-on-close-window", "main-1/cache"])


def test_ends_a_worker_whose_first_window_closed_earlier(popen):
    title = build_title("cache", "worker", "main-1/cache")
    window = _window(title)
    # The title is read from the tab: the closing window carries no user variables
    window.user_vars = {}
    window_close.on_close(_boss(), window)
    popen.assert_called_once_with(["bin-zsh", "worker-on-close-window", "main-1/cache"])


def test_does_nothing_when_a_window_of_the_tab_remains(popen):
    title = build_title("naming", "tangent", "main-1/naming")
    window_close.on_close(_boss(), _window(title, tab_length=2))
    popen.assert_not_called()


def test_does_nothing_when_kitty_is_quitting(popen):
    title = build_title("naming", "tangent", "main-1/naming")
    window_close.on_close(_boss(shutting_down=True), _window(title))
    popen.assert_not_called()


def test_does_nothing_when_the_os_window_is_closing(popen):
    title = build_title("naming", "tangent", "main-1/naming")
    window_close.on_close(_boss(os_window_ids=()), _window(title))
    popen.assert_not_called()


def test_does_nothing_for_a_sidequest_tab(popen):
    title = build_title("slug", "sidequest", "oroshi/slug")
    window_close.on_close(_boss(), _window(title))
    popen.assert_not_called()


def test_does_nothing_for_a_plain_tab(popen):
    window_close.on_close(_boss(), _window("zsh"))
    popen.assert_not_called()


def test_ignores_an_identity_without_slug(popen):
    title = build_title("cache", "worker", "1")
    window_close.on_close(_boss(), _window(title))
    popen.assert_not_called()


def test_ignores_a_title_without_identity(popen):
    title = build_title("cache", "worker", "")
    window_close.on_close(_boss(), _window(title))
    popen.assert_not_called()


def test_runs_the_window_close_hook_for_every_close(mocker):
    boss = _boss()
    window = _window(tab_length=2)
    hook = mocker.patch.object(window_close, "window_close_hook")
    window_close.on_close(boss, window)
    hook.assert_called_once_with(boss, window)


def test_skips_the_window_close_hook_when_kitty_is_quitting(mocker):
    hook = mocker.patch.object(window_close, "window_close_hook")
    window_close.on_close(_boss(shutting_down=True), _window())
    hook.assert_not_called()


def test_skips_the_window_close_hook_when_the_os_window_is_closing(mocker):
    hook = mocker.patch.object(window_close, "window_close_hook")
    window_close.on_close(_boss(os_window_ids=()), _window())
    hook.assert_not_called()


def test_runs_the_tab_close_hook_with_the_title_of_the_tab(mocker):
    title = build_title("naming", "tangent", "main-1/naming")
    hook = mocker.patch.object(window_close, "tab_close_hook")
    window_close.on_close(_boss(), _window(title))
    hook.assert_called_once_with(title)


def test_skips_the_tab_close_hook_when_a_window_of_the_tab_remains(mocker):
    hook = mocker.patch.object(window_close, "tab_close_hook")
    window_close.on_close(_boss(), _window(tab_length=2))
    hook.assert_not_called()


def test_the_window_close_hook_does_nothing_by_default():
    assert window_close.window_close_hook(_boss(), _window()) is None
