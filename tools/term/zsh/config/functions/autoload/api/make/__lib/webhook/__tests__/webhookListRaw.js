import { __, webhookListRaw } from '../webhookListRaw.js';

describe('webhookListRaw', () => {
  beforeEach(() => {
    vi.spyOn(__, 'webhookSearch').mockReturnValue({
      results: [
        {
          id: 925,
          name: 'Sync',
          url: 'https://hook.eu2.make.com/abc',
          enabled: true,
          scenarioId: 12,
        },
        {
          id: 926,
          name: 'Backup',
          url: 'https://hook.eu2.make.com/def',
          enabled: false,
          scenarioId: null,
        },
      ],
      hasMore: false,
    });
    vi.spyOn(console, 'error').mockReturnValue();
  });

  it('searches with the flags it received', async () => {
    await webhookListRaw({ query: 'sync', limit: 10 });

    expect(__.webhookSearch).toHaveBeenCalledWith({
      query: 'sync',
      limit: 10,
    });
  });

  it('prints one line per Webhook, with an empty last column when unassigned', async () => {
    const actual = await webhookListRaw({});

    expect(actual).toEqual(
      '925▮Sync▮https://hook.eu2.make.com/abc▮true▮12\n926▮Backup▮https://hook.eu2.make.com/def▮false▮',
    );
  });

  it('prints an empty line for no Webhook', async () => {
    __.webhookSearch.mockReturnValue({ results: [], hasMore: false });

    const actual = await webhookListRaw({});

    expect(actual).toEqual('');
  });

  it('warns that more results exist, and still prints the lines', async () => {
    __.webhookSearch.mockReturnValue({
      results: [{ id: 925, name: 'Sync' }],
      hasMore: true,
    });

    const actual = await webhookListRaw({});

    expect(console.error).toHaveBeenCalledWith(
      'More results exist, raise --limit',
    );
    expect(actual).toEqual('925▮Sync▮▮▮');
  });

  it('does not warn when no more results exist', async () => {
    await webhookListRaw({});

    expect(console.error).not.toHaveBeenCalled();
  });

  describe('toLine', () => {
    it('removes separators and newlines from the name', () => {
      const actual = __.toLine({
        id: 1,
        name: 'Line one\nLine▮two▯three',
        enabled: false,
      });

      expect(actual).toEqual('1▮Line one Linetwothree▮▮false▮');
    });
  });
});
