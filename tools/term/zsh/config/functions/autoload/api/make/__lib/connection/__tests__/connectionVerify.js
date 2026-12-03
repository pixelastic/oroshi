import { __, connectionVerify } from '../connectionVerify.js';

describe('connectionVerify', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ verified: true });
  });

  it('calls the test endpoint of the connection with POST', async () => {
    await connectionVerify({ id: '7' });

    expect(__.callApi).toHaveBeenCalledWith('connections/7/test', {
      method: 'POST',
    });
  });

  it.each([
    { title: 'verified', verified: true },
    { title: 'not verified', verified: false },
  ])('returns the state when $title', async ({ verified }) => {
    __.callApi.mockReturnValue({ verified });

    const actual = await connectionVerify({ id: 7 });

    expect(actual).toEqual(verified);
  });
});
