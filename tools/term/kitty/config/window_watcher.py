# Kitty watcher registered once in kitty.conf, called for each window of kitty
# Kitty caches a watcher file by path, so this file holds no logic: it reloads
# lib/window_close.py on each close, and the edits to that module apply live
import importlib
import os
import sys

# Add the current directory to Python path so we can import lib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lib.window_close as window_close


# Called by kitty when a window closes
def on_close(boss, window, data):
    importlib.reload(window_close)
    window_close.on_close(boss, window)
