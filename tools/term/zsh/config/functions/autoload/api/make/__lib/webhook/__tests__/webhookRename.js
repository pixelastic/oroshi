import { __, webhookRename } from '../webhookRename.js';

describe('webhookRename', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ hook: { id: 7 } });
    vi.spyOn(__, 'formatWebhook').mockReturnValue({ id: 'formatted' });
  });

  it('sends only the name to the endpoint of the webhook with PATCH', async () => {
    await webhookRename({ webhookId: 7, name: 'oroshi-test-b' });

    expect(__.callApi).toHaveBeenCalledWith('hooks/7', {
      method: 'PATCH',
      body: { name: 'oroshi-test-b' },
    });
  });

  it('returns the renamed webhook, formatted', async () => {
    const actual = await webhookRename({ webhookId: 7, name: 'oroshi-test-b' });

    expect(__.formatWebhook).toHaveBeenCalledWith({ id: 7 });
    expect(actual).toEqual({ id: 'formatted' });
  });
});
