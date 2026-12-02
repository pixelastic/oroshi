# Kitty watcher for the tabs of tangents and workers
# tangent-start and worker-start attach it to the window they launch, with the
# user variable "tangent" or "worker" set to <main-session-id>/<slug>.
# When the user closes the last window of such a tab, the matching *-on-close-window
# script ends the tangent or the worker in the state, so the main session learns it.
import subprocess

# User variable that marks the tab, and the script that ends it
_SCRIPTS = {"worker": "worker-on-close-window", "tangent": "tangent-on-close-window"}


# Check if another open window carries the same variable and value
def _has_sibling(boss, window, name, value):
    for tab_manager in boss.all_tab_managers:
        for tab in tab_manager.tabs:
            for other in tab.windows:
                if other.id != window.id and other.user_vars.get(name) == value:
                    return True
    return False


# Called by kitty when a window closes
def on_close(boss, window, data):
    # A kitty quit or restart is not the user closing a tab
    if data.get("reason") == "quit":
        return

    for name, script in _SCRIPTS.items():
        value = window.user_vars.get(name)
        # A bare marker has no state folder to end
        if not value or "/" not in value:
            continue
        # The tab stays alive while one of its windows is open
        if _has_sibling(boss, window, name, value):
            continue
        # bin-zsh loads the autoloaded functions, as kitty-tab-create does
        subprocess.Popen(["bin-zsh", script, value])
