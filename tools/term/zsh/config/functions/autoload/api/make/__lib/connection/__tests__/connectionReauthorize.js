import { __, connectionReauthorize } from '../connectionReauthorize.js';

describe('connectionReauthorize', () => {
  beforeEach(() => {
    vi.spyOn(__, 'connectionRead').mockReturnValue({
      id: 7,
      accountType: 'oauth',
    });
    vi.spyOn(__, 'connectionAuthorize').mockReturnValue(true);
  });

  it('authorizes the same Connection with the scopes, and returns it', async () => {
    const actual = await connectionReauthorize({ id: 7, scopes: ['user'] });

    expect(__.connectionAuthorize).toHaveBeenCalledWith({
      id: 7,
      scopes: ['user'],
    });
    expect(actual).toHaveProperty('id', 7);
  });

  it('reads the Connection again after the confirmation', async () => {
    await connectionReauthorize({ id: 7 });

    const [authorized] = __.connectionAuthorize.mock.invocationCallOrder;
    const [, lastRead] = __.connectionRead.mock.invocationCallOrder;
    expect(lastRead).toBeGreaterThan(authorized);
  });

  it('throws MAKE_CONNECTION_NOT_VERIFIED when the service refuses it', async () => {
    __.connectionAuthorize.mockReturnValue(false);

    let actual = null;
    try {
      await connectionReauthorize({ id: 7 });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'MAKE_CONNECTION_NOT_VERIFIED');
  });

  describe('for a basic Connection', () => {
    it('throws MAKE_CONNECTION_NOT_OAUTH before it opens anything', async () => {
      __.connectionRead.mockReturnValue({ id: 7, accountType: 'basic' });

      let actual = null;
      try {
        await connectionReauthorize({ id: 7 });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'MAKE_CONNECTION_NOT_OAUTH');
      expect(actual).toHaveProperty(
        'message',
        'Connection 7 is not an OAuth Connection. Update it in the Make interface',
      );
      expect(__.connectionAuthorize).not.toHaveBeenCalled();
    });
  });
});
