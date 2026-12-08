import { firostError } from 'firost';
import { buildRaw } from '../draft/buildRaw.js';
import { loadDraft } from '../draft/loadDraft.js';
import { saveDraft } from '../draft/saveDraft.js';

export let __;

/**
 * Rewrite the Cc of a Draft, and keep everything else, attachments included
 * @param {object} options - Save options
 * @param {string} options.draftId - Id of the Draft. Throws GMAIL_DRAFT_ID_MISSING if empty
 * @param {Function} options.update - Receives the current Cc header, returns the new one
 * @returns {Promise<object>} { draftId, threadId, url, cc }, the url opening the Draft in Gmail
 */
export async function saveCc(options) {
  const { draftId, update } = options;

  if (!draftId) {
    throw firostError(
      'GMAIL_DRAFT_ID_MISSING',
      'Pass the --draftId of a Draft',
    );
  }

  const draft = await __.loadDraft(draftId);
  const cc = update(draft.cc);

  const mime = await __.buildRaw({
    from: draft.from,
    to: draft.to,
    cc,
    subject: draft.subject,
    body: draft.text,
    html: draft.html,
    inReplyTo: draft.inReplyTo,
    references: draft.references,
    attachments: draft.attachments,
  });
  const saved = await __.saveDraft({
    draftId,
    threadId: draft.threadId,
    mime,
  });

  return {
    draftId: saved.id,
    threadId: saved.message.threadId,
    url: `https://mail.google.com/mail/u/0/#drafts?compose=${saved.message.id}`,
    cc,
  };
}

__ = {
  buildRaw,
  loadDraft,
  saveDraft,
};
