/**
 * Accept the dim prompt suggestion with Down, when the prompt is empty.
 * @param {Function} on - Adds a hook on an engine event
 */
export const register = (on) => {
  // Suggestion currently offered in the prompt box, if any
  let suggestion;

  on('prompt.suggest', async ($, e, next) => {
    const result = await next(e);
    suggestion = result.isShown ? e.text : undefined;
    return result;
  });

  // Claude Code drops its suggestion when a new turn starts
  on('turn.start', ($, e, next) => {
    // Subagent turns don't touch the prompt box
    if (e.agentId === undefined) {
      suggestion = undefined;
    }
    return next(e);
  });

  on('ui.key', { component: 'Prompt', key: 'down' }, async ($, e, next) => {
    const hasModifier = e.ctrl || e.shift || e.meta;
    if (suggestion === undefined || hasModifier) {
      return next(e);
    }

    // With a draft, the suggestion is hidden and Down must move the cursor
    const { text: draft } = await $.prompt.read();
    if (draft !== '') {
      return next(e);
    }

    const { isFilled } = await $.prompt.fill({ text: suggestion });
    if (!isFilled) {
      return next(e);
    }

    suggestion = undefined;
    return {};
  });
};
