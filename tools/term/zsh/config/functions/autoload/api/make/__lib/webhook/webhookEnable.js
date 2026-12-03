import { callApi } from '../callApi.js';
import { webhookRead } from './webhookRead.js';

export let __;

/**
 * Enable one Webhook of the Team, so it accepts data
 * @param {object} options - Id of the Webhook
 * @param {number|string} options.webhookId - Webhook ID
 * @returns {Promise<object>} The Webhook, formatted
 */
export async function webhookEnable(options) {
  const { webhookId } = options;

  await __.callApi(`hooks/${webhookId}/enable`, { method: 'POST' });

  // The API answers only a confirmation, so read the full Webhook
  return await __.webhookRead({ idOrUrl: webhookId });
}

__ = {
  callApi,
  webhookRead,
};
