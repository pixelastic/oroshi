import { firostError } from 'firost';
import { callApi } from '../callApi.js';
import { webhookRead } from './webhookRead.js';

export let __;

/**
 * Delete one Webhook of the Team, unless a Scenario uses it
 * @param {object} options - Id of the Webhook
 * @param {number|string} options.webhookId - Webhook ID
 * @param {boolean} [options.force] - Delete it even when a Scenario uses it
 * @returns {Promise<number|string>} The ID of the removed Webhook
 */
export async function webhookDelete(options) {
  const { webhookId, force } = options;

  // The Scenario stops working without its Webhook, so an assigned Webhook is
  // refused, unless forced
  const webhook = await __.webhookRead({ idOrUrl: webhookId });
  if (webhook.scenarioId && !force) {
    throw firostError(
      'MAKE_WEBHOOK_ASSIGNED',
      `Webhook ${webhookId} is used by Scenario ${webhook.scenarioId}`,
    );
  }

  // The API requires a confirmation only for an assigned Webhook
  const query = force ? { confirmed: true } : undefined;
  await __.callApi(`hooks/${webhookId}`, { method: 'DELETE', query });
  return webhookId;
}

__ = {
  callApi,
  webhookRead,
};
