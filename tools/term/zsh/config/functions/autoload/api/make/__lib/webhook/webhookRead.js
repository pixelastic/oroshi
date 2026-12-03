import { _ } from 'golgoth';
import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { formatWebhook } from './formatWebhook.js';
import { webhookSearch } from './webhookSearch.js';

export let __;

/**
 * Read one Webhook of the Team, from its ID or its URL
 * @param {object} options - ID or URL of the Webhook
 * @param {number|string} options.idOrUrl - Webhook ID (digits only), or Webhook URL
 * @returns {Promise<object>} The Webhook, formatted
 */
export async function webhookRead(options) {
  const idOrUrl = String(options.idOrUrl);

  // Digits only is an ID, read directly
  if (/^\d+$/.test(idOrUrl)) {
    const response = await __.callApi(`hooks/${idOrUrl}`);
    return __.formatWebhook(response.hook);
  }

  // The API has no endpoint to read a Webhook by URL, so look for it in the
  // whole list. Nothing is cached
  const { results } = await __.webhookSearch({ limit: Infinity });
  const webhook = _.find(results, { url: idOrUrl });
  if (!webhook) {
    throw firostError(
      'MAKE_WEBHOOK_NOT_FOUND',
      `No Webhook has the URL ${idOrUrl}`,
    );
  }
  return webhook;
}

__ = {
  callApi,
  formatWebhook,
  webhookSearch,
};
