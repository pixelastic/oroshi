import { __, webhookDisable } from '../webhookDisable.js';

describe('webhookDisable', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ success: true });
    vi.spyOn(__, 'webhookRead').mockReturnValue({ id: 'formatted' });
  });

  it('calls the disable endpoint of the Webhook id', async () => {
    await webhookDisable({ webhookId: 123 });

    expect(__.callApi).toHaveBeenCalledWith('hooks/123/disable', {
      method: 'POST',
    });
  });

  it('returns the Webhook, as read would', async () => {
    const actual = await webhookDisable({ webhookId: 123 });

    expect(__.webhookRead).toHaveBeenCalledWith({ idOrUrl: 123 });
    expect(actual).toEqual({ id: 'formatted' });
  });
});
