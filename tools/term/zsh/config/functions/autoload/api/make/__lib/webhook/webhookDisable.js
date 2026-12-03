import { callApi } from '../callApi.js';
import { webhookRead } from './webhookRead.js';

export let __;

/**
 * Disable one Webhook of the Team, so it stops accepting data
 * @param {object} options - Id of the Webhook
 * @param {number|string} options.webhookId - Webhook ID
 * @returns {Promise<object>} The Webhook, formatted
 */
export async function webhookDisable(options) {
  const { webhookId } = options;

  await __.callApi(`hooks/${webhookId}/disable`, { method: 'POST' });

  // The API answers only a confirmation, so read the full Webhook
  return await __.webhookRead({ idOrUrl: webhookId });
}

__ = {
  callApi,
  webhookRead,
};
