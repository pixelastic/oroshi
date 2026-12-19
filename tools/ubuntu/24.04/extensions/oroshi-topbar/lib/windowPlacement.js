import GLib from 'gi://GLib';

// Windows are placed through their WM class, listed in the workspace map.
// Example: `google-chrome --class=oroshi-real-web` opens on the workspace that
// `classes` names for it. The window moves as soon as GNOME Shell creates it,
// before it is shown, so the current workspace never sees it.
const MAP_PATH = `${GLib.get_home_dir()}/.oroshi/tools/ubuntu/24.04/workspaces.json`;
// How long a placed window may still steal the focus and the workspace
const GUARD_MS = 3000;

export class WindowPlacement {
  constructor() {
    this._displaySignal = global.display.connect(
      'window-created',
      (_display, window) => this._watch(window),
    );
    this._windowSignals = new Map();
  }

  /**
   * Place a window now, and again if its class is only set later (Wayland)
   * @param {object} window - New window
   */
  _watch(window) {
    if (this._place(window)) return;

    const signal = window.connect('notify::wm-class', () => {
      if (this._place(window)) this._unwatch(window);
    });
    this._windowSignals.set(window, signal);
    window.connect('unmanaged', () => this._unwatch(window));
  }

  /**
   * Stop watching the class of a window
   * @param {object} window - Watched window
   */
  _unwatch(window) {
    const signal = this._windowSignals.get(window);
    if (signal === undefined) return;
    window.disconnect(signal);
    this._windowSignals.delete(window);
  }

  /**
   * Read the workspace map. Nothing is cached, so an edit applies at once
   * @returns {object|null} The map, or null when it cannot be read
   */
  _readMap() {
    try {
      const [, contents] = GLib.file_get_contents(MAP_PATH);
      return JSON.parse(new TextDecoder().decode(contents));
    } catch (e) {
      console.warn(`OroshiTopbar: cannot read ${MAP_PATH}`, e);
      return null;
    }
  }

  /**
   * Move a window to the workspace the map gives for its class
   * @param {object} window - Window to place
   * @returns {boolean} True when the map lists the class
   */
  _place(window) {
    const wmClass = window.get_wm_class();
    if (!wmClass) return false;

    const map = this._readMap();
    const name = map?.classes?.[wmClass];
    if (!name) return false;

    const index = map.workspaces?.[name];
    if (!Number.isInteger(index)) {
      console.warn(
        `OroshiTopbar: class ${wmClass} names unknown workspace ${name}`,
      );
      return true;
    }

    this._guardUser();
    window.change_workspace_by_index(index, false);
    return true;
  }

  /**
   * Put the user back where they were if the new window steals the workspace
   * or the focus during the next GUARD_MS
   */
  _guardUser() {
    this._unguard();
    const manager = global.workspace_manager;
    const workspace = manager.get_active_workspace();
    const focused = global.display.focus_window;

    this._guardSignal = manager.connect('active-workspace-changed', () => {
      if (manager.get_active_workspace() === workspace) return;
      workspace.activate(global.get_current_time());
      focused?.activate(global.get_current_time());
    });
    this._guardTimeout = GLib.timeout_add(
      GLib.PRIORITY_DEFAULT,
      GUARD_MS,
      () => {
        this._unguard();
        return GLib.SOURCE_REMOVE;
      },
    );
  }

  /**
   * Stop guarding the user
   */
  _unguard() {
    if (this._guardSignal)
      global.workspace_manager.disconnect(this._guardSignal);
    if (this._guardTimeout) GLib.source_remove(this._guardTimeout);
    this._guardSignal = null;
    this._guardTimeout = null;
  }

  /**
   * Disconnect every signal
   */
  destroy() {
    this._unguard();
    global.display.disconnect(this._displaySignal);
    for (const [window, signal] of this._windowSignals) {
      window.disconnect(signal);
    }
    this._windowSignals.clear();
  }
}
