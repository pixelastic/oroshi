import { exists, read, remove, tmpDirectory } from 'firost';
import { __, deckDownload } from '../deckDownload.js';

describe('deckDownload', () => {
  let testDirectory;

  beforeEach(() => {
    testDirectory = tmpDirectory('deckDownload');
    vi.spyOn(process, 'cwd').mockReturnValue(testDirectory);
    vi.spyOn(__, 'callApi').mockImplementation((path) => {
      if (path === 'presentations/deckA') {
        return { title: 'Café Roadmap' };
      }
      return Buffer.from('%PDF-1.7');
    });
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it('reads the title of the Deck', async () => {
    await deckDownload({ deckId: 'deckA' });

    expect(__.callApi).toHaveBeenCalledWith('presentations/deckA', {
      query: { fields: 'title' },
    });
  });

  it('exports the PDF through Drive', async () => {
    await deckDownload({ deckId: 'deckA' });

    expect(__.callApi).toHaveBeenCalledWith('files/deckA/export', {
      baseUrl: 'https://www.googleapis.com/drive/v3',
      query: { mimeType: 'application/pdf' },
      isBinary: true,
    });
  });

  it('extracts the id from a Deck URL', async () => {
    await deckDownload({
      deckId: 'https://docs.google.com/presentation/d/deckA/edit#slide=id.p',
    });

    expect(__).toHaveProperty('callApi.mock.calls.0.0', 'presentations/deckA');
  });

  it('saves the PDF named after the slug of the title and returns its path', async () => {
    const actual = await deckDownload({ deckId: 'deckA' });

    expect(actual).toEqual(`${testDirectory}/cafe-roadmap.pdf`);
    expect(await read(actual)).toEqual('%PDF-1.7');
  });

  it('saves the PDF to --output', async () => {
    const output = `${testDirectory}/exports/mine.pdf`;

    const actual = await deckDownload({ deckId: 'deckA', output });

    expect(actual).toEqual(output);
    expect(await exists(output)).toEqual(true);
    expect(await exists(`${testDirectory}/cafe-roadmap.pdf`)).toEqual(false);
  });

  it('throws when no Deck is given', async () => {
    let actual = null;
    try {
      await deckDownload({});
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GSLIDE_DECK_ID_MISSING');
    expect(__.callApi).not.toHaveBeenCalled();
  });
});
