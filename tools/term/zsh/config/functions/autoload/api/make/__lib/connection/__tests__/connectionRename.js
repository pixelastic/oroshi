import { __, connectionRename } from '../connectionRename.js';

describe('connectionRename', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ connection: { id: 7 } });
    vi.spyOn(__, 'formatConnection').mockReturnValue({ id: 'formatted' });
  });

  it('sends only the name to the endpoint of the connection with PATCH', async () => {
    await connectionRename({ id: '7', name: 'oroshi-test-b' });

    expect(__.callApi).toHaveBeenCalledWith('connections/7', {
      method: 'PATCH',
      body: { name: 'oroshi-test-b' },
    });
  });

  it('returns the renamed connection, formatted', async () => {
    const actual = await connectionRename({ id: 7, name: 'oroshi-test-b' });

    expect(__.formatConnection).toHaveBeenCalledWith({ id: 7 });
    expect(actual).toEqual({ id: 'formatted' });
  });
});
