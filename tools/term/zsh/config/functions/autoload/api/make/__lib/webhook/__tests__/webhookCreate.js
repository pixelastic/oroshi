import { __, webhookCreate } from '../webhookCreate.js';

describe('webhookCreate', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getConfig').mockReturnValue({
      key: 'secret-key',
      teamId: '42',
      baseUrl: 'https://eu2.make.com',
    });
    vi.spyOn(__, 'callApi').mockReturnValue({ hook: { id: 7 } });
    vi.spyOn(__, 'formatWebhook').mockReturnValue({ id: 'formatted' });
  });

  it('sends the name, the team, the type and the three settings', async () => {
    await webhookCreate({ name: 'oroshi-test-a' });

    expect(__.callApi).toHaveBeenCalledWith('hooks', {
      method: 'POST',
      body: {
        name: 'oroshi-test-a',
        teamId: 42,
        typeName: 'gateway-webhook',
        method: false,
        headers: false,
        stringify: false,
      },
    });
  });

  it('returns the created webhook, formatted', async () => {
    const actual = await webhookCreate({ name: 'oroshi-test-a' });

    expect(__.formatWebhook).toHaveBeenCalledWith({ id: 7 });
    expect(actual).toEqual({ id: 'formatted' });
  });
});
