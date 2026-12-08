import { ccAdd } from '../ccAdd.js';
import { __ as saveCcDeps } from '../saveCc.js';

describe('ccAdd', () => {
  /**
   * Run ccAdd on a Draft with the given Cc, and read the Cc it saves
   * @param {string} cc - Current Cc of the Draft
   * @param {string[]} addresses - Addresses to add
   * @returns {Promise<string>} The Cc given to the raw builder
   */
  async function run(cc, addresses) {
    vi.spyOn(saveCcDeps, 'loadDraft').mockReturnValue({ cc, attachments: [] });
    vi.spyOn(saveCcDeps, 'buildRaw').mockReturnValue(Buffer.from('MIME'));
    vi.spyOn(saveCcDeps, 'saveDraft').mockReturnValue({
      id: 'd1',
      message: { id: 'm2', threadId: 't1' },
    });
    await ccAdd({ draftId: 'd1', addresses });
    return saveCcDeps.buildRaw.mock.calls[0][0].cc;
  }

  it.each([
    {
      title: 'adds an address to an empty Cc',
      cc: '',
      addresses: ['a@b.c'],
      expected: 'a@b.c',
    },
    {
      title: 'keeps the current Cc',
      cc: 'carol@z.com',
      addresses: ['a@b.c'],
      expected: 'carol@z.com, a@b.c',
    },
    {
      title: 'adds several addresses',
      cc: '',
      addresses: ['a@b.c', 'd@e.f'],
      expected: 'a@b.c, d@e.f',
    },
    {
      title: 'splits an argument holding a comma-separated list',
      cc: '',
      addresses: ['a@b.c,d@e.f'],
      expected: 'a@b.c, d@e.f',
    },
    {
      title: 'ignores an address already there, whatever its case',
      cc: 'Carol <carol@z.com>',
      addresses: ['CAROL@z.com', 'a@b.c'],
      expected: 'Carol <carol@z.com>, a@b.c',
    },
  ])('$title', async ({ cc, addresses, expected }) => {
    const actual = await run(cc, addresses);

    expect(actual).toEqual(expected);
  });

  it('fails with GMAIL_CC_MISSING and loads nothing without address', async () => {
    vi.spyOn(saveCcDeps, 'loadDraft');

    let actual = null;
    try {
      await ccAdd({ draftId: 'd1', addresses: [] });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GMAIL_CC_MISSING');
    expect(saveCcDeps.loadDraft).not.toHaveBeenCalled();
  });
});
