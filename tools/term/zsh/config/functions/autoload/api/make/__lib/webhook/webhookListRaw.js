import { _ } from 'golgoth';
import { rawColumn } from '@oroshi/api-shared/rawColumn.js';
import { webhookSearch } from './webhookSearch.js';

export let __;

/**
 * List the Webhooks of the Team as raw lines, one per Webhook
 * @param {object} options - Same options as search
 * @returns {Promise<string>} Raw lines, joined with a newline
 */
export async function webhookListRaw(options) {
  // Ask search for the Webhooks, with the flags we received
  const { results, hasMore } = await __.webhookSearch(options);
  if (hasMore) {
    console.error('More results exist, raise --limit');
  }

  return _.chain(results)
    .map((webhook) => __.toLine(webhook))
    .join('\n')
    .value();
}

__ = {
  /**
   * Turn one Webhook into a raw line
   * @param {object} webhook - Webhook, as returned by search
   * @returns {string} The id, name, URL, state and Scenario id, separated by ▮
   */
  toLine(webhook) {
    const { id, name, url, enabled, scenarioId } = webhook;
    return _.chain([id, name, url, enabled, scenarioId])
      .map((value) => rawColumn(value))
      .join('▮')
      .value();
  },
  webhookSearch,
};
