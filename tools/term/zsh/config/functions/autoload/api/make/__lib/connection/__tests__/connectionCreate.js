import { firostError } from 'firost';
import { __, connectionCreate } from '../connectionCreate.js';

describe('connectionCreate', () => {
  beforeEach(() => {
    vi.spyOn(__, 'getConfig').mockReturnValue({ teamId: '42' });
    vi.spyOn(__, 'callApi').mockReturnValue({ connection: { id: 7 } });
    vi.spyOn(__, 'connectionAuthorize').mockReturnValue(true);
    vi.spyOn(__, 'connectionDelete').mockReturnValue(7);
    vi.spyOn(__, 'connectionRead').mockReturnValue({ id: 7, name: 'read' });
  });

  it('creates the Connection of the service in the Team, with its name', async () => {
    await connectionCreate({ name: 'oroshi-test-a', service: 'airtable3' });

    expect(__.callApi).toHaveBeenCalledWith('connections', {
      method: 'POST',
      query: { teamId: 42 },
      body: { accountName: 'oroshi-test-a', accountType: 'airtable3' },
    });
  });

  it('authorizes the new Connection with the scopes', async () => {
    await connectionCreate({
      name: 'oroshi-test-a',
      service: 'airtable3',
      scopes: ['user'],
    });

    expect(__.connectionAuthorize).toHaveBeenCalledWith({
      id: 7,
      scopes: ['user'],
    });
  });

  it('returns the verified Connection, read again', async () => {
    const actual = await connectionCreate({
      name: 'oroshi-test-a',
      service: 'airtable3',
    });

    expect(__.connectionRead).toHaveBeenCalledWith({ id: 7 });
    expect(actual).toEqual({ id: 7, name: 'read' });
    expect(__.connectionDelete).not.toHaveBeenCalled();
  });

  describe('when the verification fails', () => {
    beforeEach(() => {
      __.connectionAuthorize.mockReturnValue(false);
    });

    it('deletes the new Connection and throws MAKE_CONNECTION_NOT_VERIFIED', async () => {
      let actual = null;
      try {
        await connectionCreate({ name: 'oroshi-test-a', service: 'airtable3' });
      } catch (error) {
        actual = error;
      }

      expect(__.connectionDelete).toHaveBeenCalledWith({ id: 7 });
      expect(actual).toHaveProperty('code', 'MAKE_CONNECTION_NOT_VERIFIED');
    });
  });

  describe('when the authorization throws', () => {
    it('deletes the new Connection and throws the same error', async () => {
      __.connectionAuthorize.mockImplementation(() => {
        throw firostError('FIROST_PROMPT_CTRL_C', 'Ctrl-C');
      });

      let actual = null;
      try {
        await connectionCreate({ name: 'oroshi-test-a', service: 'airtable3' });
      } catch (error) {
        actual = error;
      }

      expect(__.connectionDelete).toHaveBeenCalledWith({ id: 7 });
      expect(actual).toHaveProperty('code', 'FIROST_PROMPT_CTRL_C');
    });
  });

  describe('for a service without OAuth', () => {
    beforeEach(() => {
      __.callApi.mockImplementation(() => {
        throw firostError(
          'MAKE_REQUEST_FAILED',
          "400 Missing value of required parameter 'tokenType'.",
        );
      });
    });

    it('throws MAKE_CONNECTION_NOT_OAUTH and points to the Make interface', async () => {
      let actual = null;
      try {
        await connectionCreate({ name: 'oroshi-test-a', service: 'airtable2' });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'MAKE_CONNECTION_NOT_OAUTH');
      expect(actual).toHaveProperty(
        'message',
        'Service airtable2 has no OAuth. Create its Connection in the Make interface',
      );
      expect(__.connectionAuthorize).not.toHaveBeenCalled();
    });

    it('rethrows any other request error', async () => {
      __.callApi.mockImplementation(() => {
        throw firostError('MAKE_REQUEST_FAILED', '500 Server error');
      });

      let actual = null;
      try {
        await connectionCreate({ name: 'oroshi-test-a', service: 'airtable3' });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('message', '500 Server error');
    });
  });
});
