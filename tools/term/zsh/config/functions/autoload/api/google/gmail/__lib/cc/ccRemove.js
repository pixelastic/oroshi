import { _ } from 'golgoth';
import { firostError } from 'firost';
import { __ as addresses } from '../draft/buildReply.js';
import { saveCc } from './saveCc.js';

/**
 * Remove addresses from the Cc of a Draft, and keep the others
 * @param {object} options - Remove options
 * @param {string} options.draftId - Id of the Draft. Throws GMAIL_DRAFT_ID_MISSING if empty
 * @param {string[]} [options.addresses] - Addresses to remove, each one possibly a comma-separated list. One absent from the Cc is ignored, whatever its case. Excludes all
 * @param {boolean} [options.all] - Empties the Cc. Excludes addresses. Throws GMAIL_CC_CONFLICT if both are given, GMAIL_CC_MISSING if none is
 * @returns {Promise<object>} { draftId, threadId, url, cc }, the url opening the Draft in Gmail
 */
export async function ccRemove(options) {
  const { draftId, all } = options;
  const hasAddresses = !_.isEmpty(options.addresses);

  if (all && hasAddresses) {
    throw firostError(
      'GMAIL_CC_CONFLICT',
      'Pass the addresses or --all, never both',
    );
  }
  if (!all && !hasAddresses) {
    throw firostError('GMAIL_CC_MISSING', 'Pass at least one address or --all');
  }

  const removed = _.map(
    addresses.parse(..._.castArray(options.addresses || [])),
    'address',
  );
  return await saveCc({
    draftId,
    update: (cc) =>
      all
        ? ''
        : addresses.format(
            _.reject(addresses.parse(cc), ({ address }) =>
              _.includes(removed, address),
            ),
          ),
  });
}
