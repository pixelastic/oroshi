import { _ } from 'golgoth';

/**
 * Format one Webhook of the API, to keep only what is useful to read it
 * @param {object} response - The Webhook, as returned by the API
 * @returns {object} The Webhook, without the team, the type and the settings
 */
export function formatWebhook(response) {
  return _.pick(response, ['id', 'name', 'url', 'enabled', 'scenarioId']);
}
