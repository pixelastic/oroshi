/**
 * Format one Drive file of a Deck, as read from files.list, to give the search
 * the same Deck identity as the other commands
 * @param {object} file - The Drive file, as returned by the API
 * @returns {object} The Deck as { deckId, title, url, modifiedAt }
 */
export function formatDeckFile(file) {
  return {
    deckId: file.id,
    title: file.name || 'untitled',
    url: `https://docs.google.com/presentation/d/${file.id}/edit`,
    modifiedAt: file.modifiedTime,
  };
}
