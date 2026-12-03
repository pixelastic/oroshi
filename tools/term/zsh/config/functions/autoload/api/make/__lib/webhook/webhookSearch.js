import { _ } from 'golgoth';
import { callApi } from '../callApi.js';
import { defaultLimit } from '../defaultLimit.js';
import { getConfig } from '../getConfig.js';
import { pageSizes } from '../pageSizes.js';
import { paginate } from '../paginate.js';
import { formatWebhook } from './formatWebhook.js';
import { webhookType } from './webhookType.js';

export let __;

/**
 * Search the Webhooks of the Team by name, and tell if more exist
 * @param {object} [options] - Search options
 * @param {string} [options.query] - Text to look for in the names, all Webhooks by default
 * @param {number} [options.limit] - Maximum number of Webhooks
 * @returns {Promise<object>} The results (the Webhooks, formatted) and hasMore, true when more Webhooks exist than the limit
 */
export async function webhookSearch(options = {}) {
  const { query, limit = defaultLimit } = options;

  // The list of the Team carries the Scenario of each Webhook, but it has no
  // name filter. Read every Webhook, and filter the names here
  const { teamId } = await __.getConfig();
  const { items } = await __.paginate(
    async ({ offset, limit: pageLimit }) => {
      const response = await __.callApi('hooks', {
        query: {
          teamId,
          typeName: webhookType,
          'pg[offset]': offset,
          'pg[limit]': pageLimit,
        },
      });
      // Keep only the Webhooks of the Team. The API filters too, this guards the result
      return _.filter(
        response.hooks,
        (hook) =>
          String(hook.teamId) === String(teamId) &&
          hook.typeName === webhookType,
      );
    },
    { limit: Infinity, pageSize: pageSizes.webhook },
  );

  const needle = _.toLower(query || '');
  const matching = _.filter(items, (hook) =>
    _.chain(hook.name).toLower().includes(needle).value(),
  );

  // Ask for the limit as a number, as a flag gives a string
  const max = Number(limit);
  return {
    results: _.chain(matching).take(max).map(__.formatWebhook).value(),
    hasMore: matching.length > max,
  };
}

__ = {
  callApi,
  getConfig,
  paginate,
  formatWebhook,
};
