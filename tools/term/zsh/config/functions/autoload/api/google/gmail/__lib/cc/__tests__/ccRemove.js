import { ccRemove } from '../ccRemove.js';
import { __ as saveCcDeps } from '../saveCc.js';

describe('ccRemove', () => {
  /**
   * Run ccRemove on a Draft with the given Cc, and read the Cc it saves
   * @param {string} cc - Current Cc of the Draft
   * @param {object} options - Options of ccRemove, without the draftId
   * @returns {Promise<string>} The Cc given to the raw builder
   */
  async function run(cc, options) {
    vi.spyOn(saveCcDeps, 'loadDraft').mockReturnValue({ cc, attachments: [] });
    vi.spyOn(saveCcDeps, 'buildRaw').mockReturnValue(Buffer.from('MIME'));
    vi.spyOn(saveCcDeps, 'saveDraft').mockReturnValue({
      id: 'd1',
      message: { id: 'm2', threadId: 't1' },
    });
    await ccRemove({ draftId: 'd1', ...options });
    return saveCcDeps.buildRaw.mock.calls[0][0].cc;
  }

  it.each([
    {
      title: 'removes an address and keeps the others',
      cc: 'carol@z.com, a@b.c',
      options: { addresses: ['a@b.c'] },
      expected: 'carol@z.com',
    },
    {
      title: 'matches the address whatever its case and display name',
      cc: 'Carol <Carol@z.com>, a@b.c',
      options: { addresses: ['carol@Z.com'] },
      expected: 'a@b.c',
    },
    {
      title: 'splits an argument holding a comma-separated list',
      cc: 'carol@z.com, a@b.c, d@e.f',
      options: { addresses: ['a@b.c,d@e.f'] },
      expected: 'carol@z.com',
    },
    {
      title: 'succeeds when the address is not there',
      cc: 'carol@z.com',
      options: { addresses: ['a@b.c'] },
      expected: 'carol@z.com',
    },
    {
      title: 'empties the Cc with all',
      cc: 'carol@z.com, a@b.c',
      options: { all: true },
      expected: '',
    },
  ])('$title', async ({ cc, options, expected }) => {
    const actual = await run(cc, options);

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'neither address nor all is given',
      input: { draftId: 'd1', addresses: [] },
      expected: 'GMAIL_CC_MISSING',
    },
    {
      title: 'addresses and all are both given',
      input: { draftId: 'd1', addresses: ['a@b.c'], all: true },
      expected: 'GMAIL_CC_CONFLICT',
    },
  ])('fails with $expected when $title', async ({ input, expected }) => {
    vi.spyOn(saveCcDeps, 'loadDraft');

    let actual = null;
    try {
      await ccRemove(input);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', expected);
    expect(saveCcDeps.loadDraft).not.toHaveBeenCalled();
  });
});
