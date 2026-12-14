import { remove, tmpDirectory, writeJson } from 'firost';
import { getClientCredentials } from '../getClientCredentials.js';

describe('getClientCredentials', () => {
  let testDirectory;
  beforeEach(() => {
    testDirectory = tmpDirectory('google/getClientCredentials');
    vi.stubEnv('OROSHI_FOLDER_VAULT', testDirectory);
  });
  afterEach(async () => {
    vi.unstubAllEnvs();
    await remove(testDirectory);
  });

  it('reads the id and secret from client.json', async () => {
    await writeJson(
      { client_id: 'client-id', client_secret: 'client-secret' },
      `${testDirectory}/google/client.json`,
    );

    const actual = await getClientCredentials();

    expect(actual).toEqual({
      clientId: 'client-id',
      clientSecret: 'client-secret',
    });
  });

  it.each([
    { title: 'client id', content: { client_secret: 'client-secret' } },
    { title: 'client secret', content: { client_id: 'client-id' } },
  ])('throws when the $title is missing', async ({ content }) => {
    await writeJson(content, `${testDirectory}/google/client.json`);

    let actual = null;
    try {
      await getClientCredentials();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GOOGLE_CREDENTIALS_MISSING');
  });

  it('throws when client.json is missing', async () => {
    let actual = null;
    try {
      await getClientCredentials();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GOOGLE_CREDENTIALS_MISSING');
    expect(actual).toHaveProperty(
      'message',
      `Create ${testDirectory}/google/client.json with client_id and client_secret`,
    );
  });
});
