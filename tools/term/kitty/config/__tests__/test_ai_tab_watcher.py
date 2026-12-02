from unittest.mock import MagicMock, patch

import ai_tab_watcher


def _window(window_id, user_vars):
    window = MagicMock()
    window.id = window_id
    window.user_vars = user_vars
    return window


def _boss(*windows):
    boss = MagicMock()
    tab = MagicMock()
    tab.windows = list(windows)
    tab_manager = MagicMock()
    tab_manager.tabs = [tab]
    boss.all_tab_managers = [tab_manager]
    return boss


def _close(boss, window, reason="window"):
    with patch.object(ai_tab_watcher.subprocess, "Popen") as popen:
        ai_tab_watcher.on_close(boss, window, {"reason": reason})
    return popen


def test_ends_a_worker_when_its_last_window_closes():
    window = _window(1, {"worker": "main-1/cache"})
    popen = _close(_boss(), window)
    popen.assert_called_once()
    assert popen.call_args.args[0] == [
        "bin-zsh",
        "worker-on-close-window",
        "main-1/cache",
    ]


def test_ends_a_tangent_when_its_last_window_closes():
    window = _window(1, {"tangent": "main-1/naming"})
    popen = _close(_boss(), window)
    assert popen.call_args.args[0] == [
        "bin-zsh",
        "tangent-on-close-window",
        "main-1/naming",
    ]


def test_does_nothing_when_a_window_of_the_same_worker_remains():
    window = _window(1, {"worker": "main-1/cache"})
    other = _window(2, {"worker": "main-1/cache"})
    popen = _close(_boss(other), window)
    popen.assert_not_called()


def test_ignores_a_remaining_window_of_another_worker():
    window = _window(1, {"worker": "main-1/cache"})
    other = _window(2, {"worker": "main-1/naming"})
    popen = _close(_boss(other), window)
    popen.assert_called_once()


def test_does_nothing_for_a_window_without_variable():
    popen = _close(_boss(), _window(1, {}))
    popen.assert_not_called()


def test_does_nothing_when_kitty_quits():
    window = _window(1, {"worker": "main-1/cache"})
    popen = _close(_boss(), window, reason="quit")
    popen.assert_not_called()


def test_ignores_a_variable_without_slug():
    window = _window(1, {"worker": "1"})
    popen = _close(_boss(), window)
    popen.assert_not_called()
