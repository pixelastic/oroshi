import { __, webhookEnable } from '../webhookEnable.js';

describe('webhookEnable', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ success: true });
    vi.spyOn(__, 'webhookRead').mockReturnValue({ id: 'formatted' });
  });

  it('calls the enable endpoint of the Webhook id', async () => {
    await webhookEnable({ webhookId: 123 });

    expect(__.callApi).toHaveBeenCalledWith('hooks/123/enable', {
      method: 'POST',
    });
  });

  it('returns the Webhook, as read would', async () => {
    const actual = await webhookEnable({ webhookId: 123 });

    expect(__.webhookRead).toHaveBeenCalledWith({ idOrUrl: 123 });
    expect(actual).toEqual({ id: 'formatted' });
  });
});
