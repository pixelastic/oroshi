import { exists, read, remove, tmpDirectory } from 'firost';
import { __, slideDownload } from '../slideDownload.js';

describe('slideDownload', () => {
  let testDirectory;
  const CONTENT_URL = 'https://lh3.googleusercontent.test/thumb';

  beforeEach(() => {
    testDirectory = tmpDirectory('slideDownload');
    vi.spyOn(process, 'cwd').mockReturnValue(testDirectory);
    vi.spyOn(__, 'callApi').mockImplementation((path) => {
      if (path === 'presentations/deckA') {
        return {
          title: 'Café Roadmap',
          slides: [{ objectId: 'p1' }, { objectId: 'p2' }, { objectId: 'p3' }],
        };
      }
      return { contentUrl: CONTENT_URL, width: 1600, height: 900 };
    });
    vi.spyOn(__, 'fetch').mockReturnValue({
      ok: true,
      status: 200,
      arrayBuffer: () => Buffer.from('png bytes'),
    });
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it('reads the title and the Slides of the Deck in one call', async () => {
    await slideDownload({ deckId: 'deckA', slideIndex: 2 });

    expect(__.callApi).toHaveBeenCalledWith('presentations/deckA', {
      query: { fields: 'title,slides.objectId' },
    });
  });

  it('asks for the largest PNG thumbnail of the selected Slide', async () => {
    await slideDownload({ deckId: 'deckA', slideIndex: 2 });

    expect(__.callApi).toHaveBeenCalledWith(
      'presentations/deckA/pages/p2/thumbnail',
      {
        query: {
          'thumbnailProperties.mimeType': 'PNG',
          'thumbnailProperties.thumbnailSize': 'LARGE',
        },
      },
    );
  });

  it('selects the Slide by its id', async () => {
    await slideDownload({ deckId: 'deckA', slideId: 'p3' });

    expect(__).toHaveProperty(
      'callApi.mock.calls.1.0',
      'presentations/deckA/pages/p3/thumbnail',
    );
  });

  it('selects the Slide with the #slide=id. of the Deck URL', async () => {
    await slideDownload({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p1',
    });

    expect(__).toHaveProperty(
      'callApi.mock.calls.1.0',
      'presentations/deckA/pages/p1/thumbnail',
    );
  });

  it('downloads the PNG from the thumbnail URL', async () => {
    await slideDownload({ deckId: 'deckA', slideIndex: 2 });

    expect(__.fetch).toHaveBeenCalledWith(CONTENT_URL);
  });

  it('saves the PNG named after the slug of the title and the slideIndex', async () => {
    const actual = await slideDownload({ deckId: 'deckA', slideIndex: '2' });

    expect(actual).toEqual(`${testDirectory}/cafe-roadmap-slide-2.png`);
    expect(await read(actual)).toEqual('png bytes');
  });

  it('saves the PNG to --output', async () => {
    const output = `${testDirectory}/exports/mine.png`;

    const actual = await slideDownload({
      deckId: 'deckA',
      slideIndex: 2,
      output,
    });

    expect(actual).toEqual(output);
    expect(await exists(output)).toEqual(true);
  });

  it('throws when the PNG cannot be downloaded', async () => {
    __.fetch.mockReturnValue({ ok: false, status: 403 });

    let actual = null;
    try {
      await slideDownload({ deckId: 'deckA', slideIndex: 2 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DOWNLOAD_FAILED');
    expect(actual).toHaveProperty('message', `403 ${CONTENT_URL}`);
  });

  it('throws when no Deck is given', async () => {
    let actual = null;
    try {
      await slideDownload({});
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
