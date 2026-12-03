import { callApi } from '../callApi.js';
import { formatWebhook } from './formatWebhook.js';

export let __;

/**
 * Rename one Webhook. The other fields keep their value
 * @param {object} options - Id of the Webhook, and its new name
 * @param {number|string} options.webhookId - Webhook ID
 * @param {string} options.name - New name of the Webhook
 * @returns {Promise<object>} The renamed Webhook, formatted
 */
export async function webhookRename(options) {
  const { webhookId, name } = options;

  // PATCH leaves the fields that are not given untouched
  const response = await __.callApi(`hooks/${webhookId}`, {
    method: 'PATCH',
    body: { name },
  });
  return __.formatWebhook(response.hook);
}

__ = {
  callApi,
  formatWebhook,
};
