import { __, connectionAuthorize } from '../connectionAuthorize.js';

describe('connectionAuthorize', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({
      url: 'https://example.com/auth',
    });
    vi.spyOn(__, 'openBrowser').mockReturnValue();
    vi.spyOn(__, 'waitForConfirmation').mockReturnValue();
    vi.spyOn(__, 'connectionVerify').mockReturnValue(true);
  });

  it('requests the link, opens it, waits, then verifies, in this order', async () => {
    await connectionAuthorize({ id: 7 });

    expect(__.callApi).toHaveBeenCalledWith('oauth/auth/7', {
      method: 'POST',
      query: { scope: [] },
    });
    expect(__.openBrowser).toHaveBeenCalledWith('https://example.com/auth');
    expect(__.connectionVerify).toHaveBeenCalledWith({ id: 7 });
    const order = [
      __.callApi,
      __.openBrowser,
      __.waitForConfirmation,
      __.connectionVerify,
    ].map((mock) => mock.mock.invocationCallOrder[0]);
    expect(order).toEqual([...order].sort((a, b) => a - b));
  });

  it('passes the scopes to the link request', async () => {
    await connectionAuthorize({ id: 7, scopes: ['data.records:read', 'user'] });

    expect(__.callApi).toHaveBeenCalledWith('oauth/auth/7', {
      method: 'POST',
      query: { scope: ['data.records:read', 'user'] },
    });
  });

  it.each([
    { title: 'verified', input: true, expected: true },
    { title: 'not verified', input: false, expected: false },
  ])('returns the state when $title', async ({ input, expected }) => {
    __.connectionVerify.mockReturnValue(input);

    const actual = await connectionAuthorize({ id: 7 });

    expect(actual).toEqual(expected);
  });
});
