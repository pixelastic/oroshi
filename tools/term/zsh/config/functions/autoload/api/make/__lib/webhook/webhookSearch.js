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

  const { teamId, organizationId } = await __.getConfig();
  const { items, hasMore } = await __.paginate(
    async ({ offset, limit: pageLimit }) => {
      const response = await __.callApi(
        `organizations/${organizationId}/hooks`,
        {
          query: {
            teamId,
            typeName: webhookType,
            name: query || undefined,
            'pg[offset]': offset,
            'pg[limit]': pageLimit,
          },
        },
      );
      // Keep only the Webhooks of the Team. The API filters too, this guards the result
      return _.filter(
        response.hooks,
        (hook) =>
          String(hook.teamId) === String(teamId) &&
          hook.typeName === webhookType,
      );
    },
    { limit, pageSize: pageSizes.webhook },
  );

  return { results: _.map(items, __.formatWebhook), hasMore };
}

__ = {
  callApi,
  getConfig,
  paginate,
  formatWebhook,
};
