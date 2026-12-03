import subprocess

# User variable that marks a tab, and the script that ends it
_TAB_SCRIPTS = {
    "worker": "worker-on-close-window",
    "tangent": "tangent-on-close-window",
}


# Extension point called for each window that closes while kitty keeps running.
# Does nothing by default
def window_close_hook(boss, window):
    pass


# Called when the last window of a tab closes, with the user variables of that window.
# The matching *-on-close-window script ends the tangent or the worker in the state,
# so the main session learns it. Sidequest and unmarked tabs have nothing to end
def tab_close_hook(user_vars):
    for name, script in _TAB_SCRIPTS.items():
        value = user_vars.get(name)
        # A bare marker has no state folder to end
        if not value or "/" not in value:
            continue
        # bin-zsh loads the autoloaded functions, as kitty-tab-create does
        subprocess.Popen(["bin-zsh", script, value])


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

    tab_close_hook(window.user_vars)
