import { __, connectionDelete } from '../connectionDelete.js';

describe('connectionDelete', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ connection: 123 });
    vi.spyOn(__, 'connectionRead').mockReturnValue({
      id: 123,
      scenarioIds: [],
    });
  });

  it('reads the Connection, then deletes it without confirmation when no Scenario uses it', async () => {
    await connectionDelete({ id: 123 });

    expect(__.connectionRead).toHaveBeenCalledWith({ id: 123 });
    expect(__.callApi).toHaveBeenCalledWith('connections/123', {
      method: 'DELETE',
    });
  });

  it('returns the id of the removed Connection', async () => {
    const actual = await connectionDelete({ id: 123 });

    expect(actual).toEqual(123);
  });

  describe('when Scenarios use the Connection', () => {
    beforeEach(() => {
      __.connectionRead.mockReturnValue({ id: 123, scenarioIds: [925, 926] });
    });

    it('throws MAKE_CONNECTION_IN_USE and names the Scenarios', async () => {
      let actual = null;
      try {
        await connectionDelete({ id: 123 });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'MAKE_CONNECTION_IN_USE');
      expect(actual).toHaveProperty(
        'message',
        'Connection 123 is used by Scenarios 925, 926',
      );
    });

    it('does not call DELETE when it refuses', async () => {
      try {
        await connectionDelete({ id: 123 });
      } catch {
        // The refusal is checked by the previous test
      }

      expect(__.callApi).not.toHaveBeenCalled();
    });

    it('deletes it with the confirmation when forced', async () => {
      const actual = await connectionDelete({ id: 123, force: true });

      expect(__.callApi).toHaveBeenCalledWith('connections/123', {
        method: 'DELETE',
        query: { confirmed: true },
      });
      expect(actual).toEqual(123);
    });
  });
});
