import { __, webhookRead } from '../webhookRead.js';

describe('webhookRead', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({
      hook: { id: 123, name: 'raw' },
    });
    vi.spyOn(__, 'webhookSearch').mockReturnValue({
      results: [
        { id: 1, url: 'https://hook.eu2.make.com/aaa' },
        { id: 2, url: 'https://hook.eu2.make.com/bbb' },
      ],
      hasMore: false,
    });
    vi.spyOn(__, 'formatWebhook').mockImplementation((webhook) => ({
      id: webhook.id,
      formatted: true,
    }));
  });

  it.each([
    { title: 'a number', input: 123 },
    { title: 'a string of digits', input: '123' },
  ])('reads the hook endpoint of $title', async ({ input }) => {
    await webhookRead({ idOrUrl: input });

    expect(__.callApi).toHaveBeenCalledWith('hooks/123');
    expect(__.webhookSearch).not.toHaveBeenCalled();
  });

  it('returns the formatted webhook of an ID', async () => {
    const actual = await webhookRead({ idOrUrl: '123' });

    expect(__.formatWebhook).toHaveBeenCalledWith({ id: 123, name: 'raw' });
    expect(actual).toEqual({ id: 123, formatted: true });
  });

  it('searches the whole list to resolve a URL', async () => {
    await webhookRead({ idOrUrl: 'https://hook.eu2.make.com/bbb' });

    expect(__.webhookSearch).toHaveBeenCalledWith({ limit: Infinity });
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('returns the webhook that has the URL', async () => {
    const actual = await webhookRead({
      idOrUrl: 'https://hook.eu2.make.com/bbb',
    });

    expect(actual).toEqual({
      id: 2,
      url: 'https://hook.eu2.make.com/bbb',
    });
  });

  it('throws MAKE_WEBHOOK_NOT_FOUND when no webhook has the URL', async () => {
    let actual = null;
    try {
      await webhookRead({ idOrUrl: 'https://hook.eu2.make.com/zzz' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'MAKE_WEBHOOK_NOT_FOUND');
  });
});
