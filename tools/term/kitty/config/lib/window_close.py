import subprocess

from lib.ai_tabs import parse_title

# Tab kind, and the script that ends it
_TAB_SCRIPTS = {
    "worker": "worker-on-close-window",
    "tangent": "tangent-on-close-window",
}


# Extension point called for each window that closes while kitty keeps running.
# Does nothing by default
def window_close_hook(boss, window):
    pass


# Called when the last window of a tab closes, with the title of that tab.
# The matching *-on-close-window script ends the tangent or the worker in the state,
# so the main session learns it. Sidequest and plain tabs have nothing to end
def tab_close_hook(title):
    _, kind, identity = parse_title(title)
    script = _TAB_SCRIPTS.get(kind)
    # An identity without a slug has no state folder to end
    if not script or "/" not in identity:
        return
    # bin-zsh loads the autoloaded functions, as kitty-tab-create does
    subprocess.Popen(["bin-zsh", script, identity])


# Called by window_watcher when a window closes
def on_close(boss, window):
    # A kitty quit or restart is not the user closing a tab
    if boss.shutting_down:
        return

    # The whole OS window is closing, not one of its windows
    tab = window.tabref()
    if tab.os_window_id not in boss.os_window_map:
        return

    window_close_hook(boss, window)

    # The tab stays alive while another window is open
    if len(tab) > 1:
        return

    tab_close_hook(tab.effective_title)
