import { callApi } from '../callApi.js';
import { getConfig } from '../getConfig.js';
import { formatWebhook } from './formatWebhook.js';
import { webhookType } from './webhookType.js';

export let __;

/**
 * Create one Webhook in the Team. Make gives it a new token and URL
 * @param {object} options - Content of the Webhook
 * @param {string} options.name - Name of the Webhook
 * @returns {Promise<object>} The new Webhook, formatted
 */
export async function webhookCreate(options) {
  const { name } = options;

  const { teamId } = await __.getConfig();

  // The API requires the three settings. They stay off to receive the payload as is
  const response = await __.callApi('hooks', {
    method: 'POST',
    body: {
      name,
      teamId: Number(teamId),
      typeName: webhookType,
      method: false,
      headers: false,
      stringify: false,
    },
  });
  return __.formatWebhook(response.hook);
}

__ = {
  callApi,
  formatWebhook,
  getConfig,
};
