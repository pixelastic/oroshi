import { renderSubagents } from './renderSubagents.js';

/**
 * Read the sub-agent icon and colors from the generated theme files
 * @param {object} $ - Engine interface
 * @returns {Promise<object>} Sub-agent icon and ANSI colors of the theme
 */
async function readTheme($) {
  const root = await $.env.get('OROSHI_ROOT');
  const dist = `${root}/tools/term/zsh/config/theming/dist`;
  const icons = JSON.parse(await $.fs.read(`${dist}/icons.json`));
  const colors = JSON.parse(await $.fs.read(`${dist}/colors.json`));
  const ansi = (name) => colors[`claude-spinoff-subagent-${name}`].ansi;

  return {
    icon: icons.claude.spinoff.subagent,
    colors: {
      pending: ansi('pending'),
      reviewCode: ansi('review-code'),
      reviewSpec: ansi('review-spec'),
      running: ansi('running'),
    },
  };
}

/**
 * Redraw the status bar once the event has changed the list of subagents
 * @param {object} $ - Engine interface
 * @param {object} e - Event input
 * @param {Function} next - Rest of the event chain
 * @returns {Promise<object>} Event result
 */
async function redraw($, e, next) {
  const result = await next(e);
  $.ui.invalidate('ui.render');
  return result;
}

/**
 * Redraw on a subagent turn only: a main turn leaves the list unchanged
 * @param {object} $ - Engine interface
 * @param {object} e - Turn event input
 * @param {Function} next - Rest of the event chain
 * @returns {Promise<object>} Event result
 */
async function redrawOnSubagent($, e, next) {
  if (e.agentId === undefined) {
    return next(e);
  }
  return redraw($, e, next);
}

/**
 * Draw one icon per active subagent in the status bar, from the live list, and
 * hide the native agent rows.
 * @param {Function} on - Adds a hook on an engine event
 */
export const register = (on) => {
  // Icon and colors, read at the first redraw
  let theme;

  on('agent.spawn', redraw);
  on('turn.start', redrawOnSubagent);
  on('turn.complete', redrawOnSubagent);

  // The status bar icons replace the native agent rows under the prompt
  on('ui.render', { component: 'AgentRow' }, ($, e, next) =>
    next({ ...e, props: { ...e.props, isHidden: true } }),
  );

  on('ui.render', { component: 'StatusLine' }, async ($, e, next) => {
    if (e.props.text === null) {
      return next(e);
    }

    theme ??= await readTheme($);
    const agents = await $.agent.list();
    const text = renderSubagents(e.props.text, agents, theme);
    return next({ ...e, props: { ...e.props, text } });
  });
};
