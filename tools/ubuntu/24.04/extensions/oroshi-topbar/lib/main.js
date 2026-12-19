import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import { WindowPlacement } from './windowPlacement.js';

const HOME = GLib.get_home_dir();
const MODES_DIR = `${HOME}/local/state/modes`;
const COLORS_PATH = `${HOME}/.oroshi/tools/term/zsh/config/theming/dist/colors.json`;
const CHROME_PORT = 39222;
const CHROME_PROBE_INTERVAL_SECONDS = 2;
const CHROME_ICON = {
  icon: 'chrome-running.svg',
  color: 'modes-chrome-running',
};

const INDICATORS = [
  {
    name: 'sound',
    file: 'sound',
    defaultValue: 'disabled',
    values: {
      enabled: { icon: 'sound-enabled.svg', color: 'modes-sound-enabled' },
      disabled: { icon: 'sound-disabled.svg', color: 'modes-sound-disabled' },
    },
  },
  {
    name: 'autosubmit',
    file: 'mic2txt-autosubmit',
    defaultValue: 'enabled',
    values: {
      enabled: {
        icon: 'autosubmit-enabled.svg',
        color: 'modes-autosubmit-enabled',
      },
      disabled: {
        icon: 'autosubmit-disabled.svg',
        color: 'modes-autosubmit-disabled',
      },
      clipboard: {
        icon: 'autosubmit-clipboard.svg',
        color: 'modes-autosubmit-clipboard',
      },
    },
  },
  {
    name: 'model',
    file: 'mic2txt-model',
    defaultValue: 'together',
    values: {
      together: { icon: 'model-together.svg', color: 'modes-model-together' },
      groq: { icon: 'model-groq.svg', color: 'modes-model-groq' },
      parakeet: { icon: 'model-parakeet.svg', color: 'modes-model-parakeet' },
    },
  },
  {
    name: 'postprocess',
    file: 'mic2txt-postprocess',
    defaultValue: 'none',
    values: {
      none: { hidden: true },
      midjourney: {
        icon: 'postprocess-midjourney.svg',
        color: 'modes-postprocess-midjourney',
      },
    },
  },
];

class OroshiTopbar {
  constructor() {
    this._libPath = Gio.File.new_for_uri(import.meta.url)
      .get_parent()
      .get_path();
    this._iconsDirectory = `${this._libPath}/icons`;
    this._colors = {};
    this._entries = [];
    this._monitors = [];
    this._chromeCancellable = new Gio.Cancellable();
    this._chromeTimer = null;

    this._button = new PanelMenu.Button(0.0, 'OroshiTopbar', false);
    this._box = new St.BoxLayout({
      style_class: 'panel-status-indicators-box',
    });
    this._button.add_child(this._box);

    this._loadColors();
    this._createIndicators();
    this._createChromeIndicator();
    this._setupMonitors();
    this._startChromeProbe();
    this._windowPlacement = new WindowPlacement();

    Main.panel.addToStatusArea('oroshi-topbar', this._button, 0, 'right');
  }

  /**
   * Parse dist/colors.json and extract all modes-* hex values
   */
  _loadColors() {
    try {
      const file = Gio.File.new_for_path(COLORS_PATH);
      const [, contents] = file.load_contents(null);
      const json = JSON.parse(new TextDecoder().decode(contents));

      this._colors = {};
      for (const key of Object.keys(json)) {
        if (key.startsWith('modes-')) {
          this._colors[key] = json[key].hex;
        }
      }
    } catch (e) {
      console.error('OroshiTopbar: failed to load colors', e);
    }
  }

  /**
   * Read a mode value from its store file, falling back to the default
   * @param {object} config - Indicator config from INDICATORS
   * @returns {string} Current mode value
   */
  _readMode(config) {
    try {
      const file = Gio.File.new_for_path(`${MODES_DIR}/${config.file}`);
      const [, contents] = file.load_contents(null);
      const value = new TextDecoder().decode(contents).trim();
      if (value in config.values) return value;
      return config.defaultValue;
    } catch (_e) {
      return config.defaultValue;
    }
  }

  /**
   * Resolve the icon+color mapping for a given indicator value
   * @param {object} config - Indicator config from INDICATORS
   * @param {string} value - Current mode value
   * @returns {object} { icon, color } mapping
   */
  _resolveMapping(config, value) {
    return config.values[value] || config.values[config.defaultValue];
  }

  /**
   * Build a Gio.BytesIcon from an SVG file, injecting the given hex color
   * @param {string} filename - SVG filename in the icons directory
   * @param {string} hex - Hex color to replace currentColor with
   * @returns {Gio.BytesIcon} Icon with baked-in color
   */
  _makeGicon(filename, hex) {
    const file = Gio.File.new_for_path(`${this._iconsDirectory}/${filename}`);
    const [, contents] = file.load_contents(null);
    let svg = new TextDecoder().decode(contents);
    svg = svg.replaceAll('currentColor', hex);
    return new Gio.BytesIcon({
      bytes: new GLib.Bytes(new TextEncoder().encode(svg)),
    });
  }

  /**
   * Show or hide an indicator and, when shown, set its icon and color
   * @param {object} entry - Entry from this._entries
   * @param {object} mapping - { icon, color } or { hidden } mapping
   */
  _applyMapping(entry, mapping) {
    entry.bin.visible = !mapping.hidden;
    if (mapping.hidden) return;

    const hex = this._colors[mapping.color] || '#ffffff';
    entry.icon.gicon = this._makeGicon(mapping.icon, hex);
  }

  /**
   * Create one St.Icon widget per indicator, each wrapped in an St.Bin, and add to the box
   */
  _createIndicators() {
    for (const config of INDICATORS) {
      const value = this._readMode(config);
      const mapping = this._resolveMapping(config, value);
      const icon = new St.Icon({
        icon_size: 20,
        style_class: 'system-status-icon oroshi-mode-icon',
      });

      const bin = new St.Bin({ child: icon });
      this._box.add_child(bin);

      const entry = { config, icon, bin, value };
      this._applyMapping(entry, mapping);
      this._entries.push(entry);
    }
  }

  /**
   * Create the Chrome indicator, hidden until the debugging port answers.
   * It is a state, not a mode, so it stays out of this._entries.
   */
  _createChromeIndicator() {
    this._chromeIcon = new St.Icon({
      icon_size: 20,
      style_class: 'system-status-icon oroshi-mode-icon',
    });
    this._chromeBin = new St.Bin({ child: this._chromeIcon, visible: false });
    this._box.add_child(this._chromeBin);
    this._applyChromeColor();
  }

  /**
   * Set the Chrome icon from the current colors
   */
  _applyChromeColor() {
    const hex = this._colors[CHROME_ICON.color] || '#ffffff';
    this._chromeIcon.gicon = this._makeGicon(CHROME_ICON.icon, hex);
  }

  /**
   * Probe the debugging port now, then on a timer
   */
  _startChromeProbe() {
    this._probeChrome();
    this._chromeTimer = GLib.timeout_add_seconds(
      GLib.PRIORITY_DEFAULT,
      CHROME_PROBE_INTERVAL_SECONDS,
      () => {
        this._probeChrome();
        return GLib.SOURCE_CONTINUE;
      },
    );
  }

  /**
   * Connect to the debugging port without blocking the shell, then show the
   * Chrome indicator if the connection succeeds and hide it otherwise
   */
  _probeChrome() {
    const client = new Gio.SocketClient({ timeout: 1 });
    client.connect_to_host_async(
      `127.0.0.1:${CHROME_PORT}`,
      CHROME_PORT,
      this._chromeCancellable,
      (_client, result) => {
        let connection = null;
        try {
          connection = client.connect_to_host_finish(result);
        } catch (e) {
          if (e.matches(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED)) return;
        }
        connection?.close(null);
        this._chromeBin.visible = connection !== null;
      },
    );
  }

  /**
   * Re-read a single indicator's mode file and update icon + color
   * @param {object} entry - Entry from this._entries
   */
  _updateIndicator(entry) {
    const value = this._readMode(entry.config);
    if (value === entry.value) return;

    entry.value = value;
    this._applyMapping(entry, this._resolveMapping(entry.config, value));
  }

  /**
   * Re-read colors.json and re-apply colors to all indicators
   */
  _refreshColors() {
    this._loadColors();
    for (const entry of this._entries) {
      this._applyMapping(
        entry,
        this._resolveMapping(entry.config, entry.value),
      );
    }
    this._applyChromeColor();
  }

  /**
   * Set up Gio.FileMonitors on the modes directory and colors.json
   */
  _setupMonitors() {
    // Ensure the modes directory exists so we can monitor it
    const modesDirectory = Gio.File.new_for_path(MODES_DIR);
    try {
      modesDirectory.make_directory_with_parents(null);
    } catch (_e) {
      // Already exists
    }

    const modesMonitor = modesDirectory.monitor_directory(
      Gio.FileMonitorFlags.NONE,
      null,
    );
    modesMonitor.connect('changed', (_monitor, file, _other, eventType) => {
      if (eventType !== Gio.FileMonitorEvent.CHANGES_DONE_HINT) return;

      const basename = file.get_basename();
      for (const entry of this._entries) {
        if (entry.config.file === basename) {
          this._updateIndicator(entry);
          break;
        }
      }
    });
    this._monitors.push(modesMonitor);

    const colorsFile = Gio.File.new_for_path(COLORS_PATH);
    const colorsMonitor = colorsFile.monitor_file(
      Gio.FileMonitorFlags.NONE,
      null,
    );
    colorsMonitor.connect('changed', (_monitor, _file, _other, eventType) => {
      if (eventType !== Gio.FileMonitorEvent.CHANGES_DONE_HINT) return;
      this._refreshColors();
    });
    this._monitors.push(colorsMonitor);
  }

  /**
   * Tear down all monitors, remove the panel button, release references
   */
  destroy() {
    this._windowPlacement.destroy();
    GLib.source_remove(this._chromeTimer);
    this._chromeTimer = null;
    this._chromeCancellable.cancel();
    for (const monitor of this._monitors) {
      monitor.cancel();
    }
    this._monitors = [];
    this._entries = [];
    this._button.destroy();
    this._button = null;
  }
}

/**
 * Bootstrap the OroshiTopbar panel indicators
 * @returns {OroshiTopbar} Controller with a destroy() method
 */
export function setup() {
  return new OroshiTopbar();
}
