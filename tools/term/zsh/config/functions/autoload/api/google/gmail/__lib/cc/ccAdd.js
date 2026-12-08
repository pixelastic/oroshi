import { _ } from 'golgoth';
import { firostError } from 'firost';
import { __ as addresses } from '../draft/buildReply.js';
import { saveCc } from './saveCc.js';

/**
 * Add addresses to the Cc of a Draft, and keep the current ones
 * @param {object} options - Add options
 * @param {string} options.draftId - Id of the Draft. Throws GMAIL_DRAFT_ID_MISSING if empty
 * @param {string[]} options.addresses - Addresses to add, each one possibly a comma-separated list. One already in the Cc is ignored, whatever its case. Throws GMAIL_CC_MISSING if empty
 * @returns {Promise<object>} { draftId, threadId, url, cc }, the url opening the Draft in Gmail
 */
export async function ccAdd(options) {
  const { draftId } = options;

  if (_.isEmpty(options.addresses)) {
    throw firostError('GMAIL_CC_MISSING', 'Pass at least one address');
  }

  const added = addresses.parse(..._.castArray(options.addresses));
  return await saveCc({
    draftId,
    update: (cc) =>
      addresses.format(_.uniqBy([...addresses.parse(cc), ...added], 'address')),
  });
}
