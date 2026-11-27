import { __, deckCreate } from '../deckCreate.js';

describe('deckCreate', () => {
  const DRIVE_URL = 'https://www.googleapis.com/drive/v3';

  beforeEach(() => {
    vi.spyOn(__, 'getConfig').mockReturnValue({ slidesFolderId: 'folderA' });
    vi.spyOn(__, 'callApi').mockImplementation((path) => {
      if (path === 'files') {
        return { id: 'deckA' };
      }
      if (path === 'presentations/deckA') {
        return { slides: [{ objectId: 'firstSlide' }] };
      }
      return {};
    });
    vi.spyOn(__, 'deckRead').mockReturnValue({ deckId: 'read' });
  });

  /**
   * Find the arguments of the first call to a path
   * @param {string} path - Path given to callApi
   * @returns {Array} The arguments of the call
   */
  function callTo(path) {
    return __.callApi.mock.calls.find((call) => call[0] === path);
  }

  describe('folder', () => {
    it('creates the Deck in the default folder of the account', async () => {
      await deckCreate({ title: 'Roadmap' });

      expect(callTo('files')[1]).toMatchObject({
        baseUrl: DRIVE_URL,
        method: 'POST',
        body: {
          name: 'Roadmap',
          mimeType: 'application/vnd.google-apps.presentation',
          parents: ['folderA'],
        },
      });
    });

    it.each([
      {
        title: 'folder ID',
        directory: 'folderB',
      },
      {
        title: 'folder URL',
        directory: 'https://drive.google.com/drive/folders/folderB?usp=sharing',
      },
    ])('overrides the default with a $title', async ({ directory }) => {
      await deckCreate({ title: 'Roadmap', directory });

      expect(callTo('files')[1]).toHaveProperty('body.parents', ['folderB']);
    });

    it('uses --directory when there is no default folder', async () => {
      __.getConfig.mockReturnValue({});

      await deckCreate({ title: 'Roadmap', directory: 'folderB' });

      expect(callTo('files')[1]).toHaveProperty('body.parents', ['folderB']);
    });

    it('throws GSLIDE_FOLDER_REQUIRED without any folder', async () => {
      __.getConfig.mockReturnValue({});

      let actual = null;
      try {
        await deckCreate({ title: 'Roadmap' });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'GSLIDE_FOLDER_REQUIRED');
      expect(__.callApi).not.toHaveBeenCalled();
    });
  });

  describe('title', () => {
    it.each([
      { title: 'undefined', value: undefined },
      { title: 'empty', value: '' },
    ])('throws GSLIDE_MISSING_ARGUMENT when $title', async ({ value }) => {
      let actual = null;
      try {
        await deckCreate({ title: value });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'GSLIDE_MISSING_ARGUMENT');
      expect(__.callApi).not.toHaveBeenCalled();
    });

    it('writes the title in a text box of the first slide', async () => {
      await deckCreate({ title: 'Roadmap' });

      const [, { method, body }] = callTo('presentations/deckA:batchUpdate');
      const requests = body.requests;
      const slideId = requests[0].createSlide.objectId;
      const shape = requests[1].createShape;
      expect(method).toEqual('POST');
      expect(requests[0].createSlide).toMatchObject({
        insertionIndex: 0,
        slideLayoutReference: { predefinedLayout: 'BLANK' },
      });
      expect(shape).toMatchObject({
        shapeType: 'TEXT_BOX',
        elementProperties: { pageObjectId: slideId },
      });
      expect(requests).toHaveProperty('2.insertText', {
        objectId: shape.objectId,
        text: 'Roadmap',
      });
    });

    it('removes the default slide of the new Deck', async () => {
      await deckCreate({ title: 'Roadmap' });

      const [, { body }] = callTo('presentations/deckA:batchUpdate');
      expect(body.requests.at(-1)).toEqual({
        deleteObject: { objectId: 'firstSlide' },
      });
    });
  });

  describe('output', () => {
    it('returns the Deck, as read after the update', async () => {
      const actual = await deckCreate({ title: 'Roadmap' });

      expect(__.deckRead).toHaveBeenCalledWith({ deckId: 'deckA' });
      expect(actual).toEqual({ deckId: 'read' });
    });

    it('reads the Deck after the slides are written', async () => {
      await deckCreate({ title: 'Roadmap' });

      const updateOrder = __.callApi.mock.invocationCallOrder.at(-1);
      expect(__.deckRead.mock.invocationCallOrder[0]).toBeGreaterThan(
        updateOrder,
      );
    });
  });
});
