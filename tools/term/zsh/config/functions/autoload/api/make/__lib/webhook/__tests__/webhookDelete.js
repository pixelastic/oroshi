import { __, webhookDelete } from '../webhookDelete.js';

describe('webhookDelete', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ hook: 123 });
    vi.spyOn(__, 'webhookRead').mockReturnValue({
      id: 123,
      scenarioId: null,
    });
  });

  it('reads the Webhook, then deletes it without confirmation when it has no Scenario', async () => {
    await webhookDelete({ webhookId: 123 });

    expect(__.webhookRead).toHaveBeenCalledWith({ idOrUrl: 123 });
    expect(__.callApi).toHaveBeenCalledWith('hooks/123', {
      method: 'DELETE',
    });
  });

  it('returns the id of the removed Webhook', async () => {
    const actual = await webhookDelete({ webhookId: 123 });

    expect(actual).toEqual(123);
  });

  describe('when the Webhook has a Scenario', () => {
    beforeEach(() => {
      __.webhookRead.mockReturnValue({ id: 123, scenarioId: 925 });
    });

    it('throws MAKE_WEBHOOK_ASSIGNED and names the Scenario', async () => {
      let actual = null;
      try {
        await webhookDelete({ webhookId: 123 });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'MAKE_WEBHOOK_ASSIGNED');
      expect(actual).toHaveProperty(
        'message',
        'Webhook 123 is used by Scenario 925',
      );
    });

    it('does not call DELETE when it refuses', async () => {
      try {
        await webhookDelete({ webhookId: 123 });
      } catch {
        // The refusal is checked by the previous test
      }

      expect(__.callApi).not.toHaveBeenCalled();
    });

    it('deletes it with the confirmation when forced', async () => {
      const actual = await webhookDelete({ webhookId: 123, force: true });

      expect(__.callApi).toHaveBeenCalledWith('hooks/123', {
        method: 'DELETE',
        query: { confirmed: true },
      });
      expect(actual).toEqual(123);
    });
  });
});
