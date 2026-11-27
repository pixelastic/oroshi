import { firostError } from 'firost';
import { getConfig } from '@oroshi/google/getConfig.js';
import { parseDirectoryId } from '@oroshi/google/parseDirectoryId.js';
import { callApi } from '../callApi.js';
import { deckRead } from './deckRead.js';

export let __;

const DRIVE_URL = 'https://www.googleapis.com/drive/v3';
const SLIDES_MIME_TYPE = 'application/vnd.google-apps.presentation';
const TITLE_SLIDE_ID = 'titleSlide';
const TITLE_BOX_ID = 'titleBox';
// The title box fits the default 720 x 405 points page
const TITLE_BOX = { x: 40, y: 40, width: 640, height: 60 };

/**
 * Create a Google Slides Deck, with its title in a text box of the first Slide
 * @param {object} options - Title and destination of the Deck
 * @param {string} options.title - Title of the Deck. Throws GSLIDE_MISSING_ARGUMENT if empty
 * @param {string} [options.directory] - Drive folder URL or ID, defaults to the Slides folder of the selected account (OROSHI_GOOGLE_DRIVE_SLIDES_FOLDER_ID, suffixed with _PERSO for --account perso). Throws GSLIDE_FOLDER_REQUIRED if there is none
 * @returns {Promise<object>} The created Deck, as deck-read prints it
 */
export async function deckCreate(options) {
  const { title } = options;
  // The title is both the name of the Deck and the text of its first Slide
  if (!title) {
    throw firostError('GSLIDE_MISSING_ARGUMENT', 'Pass the title of the Deck');
  }

  const { slidesFolderId } = await __.getConfig();
  const parentId = parseDirectoryId(options.directory || slidesFolderId);
  // Unlike Docs, a Deck never lands at the root of the Drive by accident
  if (!parentId) {
    throw firostError(
      'GSLIDE_FOLDER_REQUIRED',
      'Pass --directory, or set the default Slides folder of the account',
    );
  }

  // Drive creates the Deck straight into its folder, with one default Slide
  const file = await __.callApi('files', {
    baseUrl: DRIVE_URL,
    method: 'POST',
    query: { fields: 'id', supportsAllDrives: true },
    body: { name: title, mimeType: SLIDES_MIME_TYPE, parents: [parentId] },
  });
  const deckId = file.id;

  const deck = await __.callApi(`presentations/${deckId}`, {
    query: { fields: 'slides.objectId' },
  });
  await __.callApi(`presentations/${deckId}:batchUpdate`, {
    method: 'POST',
    body: { requests: __.buildTitleRequests(title, deck.slides[0].objectId) },
  });

  return await __.deckRead({ deckId });
}

__ = {
  /**
   * Build the requests that replace the default Slide with a BLANK Slide
   * holding the title in a text box
   * @param {string} title - Title of the Deck
   * @param {string} defaultSlideId - Object ID of the default Slide to remove
   * @returns {object[]} The requests of presentations.batchUpdate
   */
  buildTitleRequests(title, defaultSlideId) {
    const { x, y, width, height } = TITLE_BOX;
    return [
      {
        createSlide: {
          objectId: TITLE_SLIDE_ID,
          insertionIndex: 0,
          slideLayoutReference: { predefinedLayout: 'BLANK' },
        },
      },
      {
        createShape: {
          objectId: TITLE_BOX_ID,
          shapeType: 'TEXT_BOX',
          elementProperties: {
            pageObjectId: TITLE_SLIDE_ID,
            size: {
              width: { magnitude: width, unit: 'PT' },
              height: { magnitude: height, unit: 'PT' },
            },
            transform: {
              scaleX: 1,
              scaleY: 1,
              translateX: x,
              translateY: y,
              unit: 'PT',
            },
          },
        },
      },
      { insertText: { objectId: TITLE_BOX_ID, text: title } },
      { deleteObject: { objectId: defaultSlideId } },
    ];
  },

  callApi,
  deckRead,
  getConfig,
};
