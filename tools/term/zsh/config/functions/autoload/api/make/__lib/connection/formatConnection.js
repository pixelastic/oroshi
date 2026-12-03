import { _ } from 'golgoth';

/**
 * Format one Connection of the API, to keep only what is useful to read it.
 * The allow-list keeps any secret or unknown field out of every output
 * @param {object} response - The Connection, as returned by the API
 * @returns {object} The Connection, with the provider fields grouped under metadata and the Scenario IDs
 */
export function formatConnection(response) {
  const connection = _.pick(response, [
    'id',
    'name',
    'accountName',
    'accountLabel',
    'accountType',
    'expire',
    'theme',
  ]);

  return {
    ...connection,
    scenarioIds: _.map(response.scenarioUsages, 'id'),
    metadata: {
      ..._.pick(response.metadata, ['type', 'value']),
      uid: response.uid,
    },
  };
}
