import { remove, tmpDirectory, writeJson } from 'firost';
import { __, getConfig } from '../getConfig.js';

describe('getConfig', () => {
  let testDirectory;
  beforeEach(async () => {
    testDirectory = tmpDirectory('google/getConfig');
    vi.stubEnv('OROSHI_FOLDER_VAULT', testDirectory);
    vi.stubEnv('OROSHI_GOOGLE_DRIVE_DOCS_FOLDER_ID', 'docs-folder');
    vi.stubEnv('OROSHI_GOOGLE_DRIVE_SLIDES_FOLDER_ID', 'slides-folder');
    vi.stubEnv('OROSHI_GOOGLE_DRIVE_DOCS_FOLDER_ID_PERSO', 'docs-folder-perso');
    vi.stubEnv(
      'OROSHI_GOOGLE_DRIVE_SLIDES_FOLDER_ID_PERSO',
      'slides-folder-perso',
    );
    vi.stubEnv('OROSHI_MD2GDOC_REFERENCE_DOC', '/config/reference.docx');
    await writeJson(
      { client_id: 'client-id', client_secret: 'client-secret' },
      `${testDirectory}/google/client.json`,
    );
    await writeJson(
      { refresh_token: 'default-refresh' },
      `${testDirectory}/google/tokens.json`,
    );
    await writeJson(
      { refresh_token: 'perso-refresh' },
      `${testDirectory}/google/tokens-perso.json`,
    );
  });
  afterEach(async () => {
    __.account = null;
    vi.unstubAllEnvs();
    await remove(testDirectory);
  });

  it.each([
    {
      title: 'default account',
      input: null,
      expected: {
        tokens: { refresh_token: 'default-refresh' },
        docsFolderId: 'docs-folder',
        slidesFolderId: 'slides-folder',
      },
    },
    {
      title: 'personal account',
      input: 'perso',
      expected: {
        tokens: { refresh_token: 'perso-refresh' },
        docsFolderId: 'docs-folder-perso',
        slidesFolderId: 'slides-folder-perso',
      },
    },
  ])(
    'returns the tokens, the client and the folders of the $title',
    async ({ input, expected }) => {
      __.account = input;

      const actual = await getConfig();

      expect(actual).toEqual({
        clientId: 'client-id',
        clientSecret: 'client-secret',
        referenceDoc: '/config/reference.docx',
        ...expected,
      });
    },
  );

  it('ignores the unsuffixed variables for the personal account', async () => {
    __.account = 'perso';
    vi.stubEnv('OROSHI_GOOGLE_DRIVE_DOCS_FOLDER_ID_PERSO', '');
    vi.stubEnv('OROSHI_GOOGLE_DRIVE_SLIDES_FOLDER_ID_PERSO', '');

    const actual = await getConfig();

    expect(actual).toHaveProperty('docsFolderId', '');
    expect(actual).toHaveProperty('slidesFolderId', '');
  });

  it.each([
    { title: 'default account', input: null },
    { title: 'personal account', input: 'perso' },
  ])(
    'returns empty folders when the variables of the $title are not set',
    async ({ input }) => {
      __.account = input;
      vi.stubEnv('OROSHI_GOOGLE_DRIVE_DOCS_FOLDER_ID', '');
      vi.stubEnv('OROSHI_GOOGLE_DRIVE_SLIDES_FOLDER_ID', '');
      vi.stubEnv('OROSHI_GOOGLE_DRIVE_DOCS_FOLDER_ID_PERSO', '');
      vi.stubEnv('OROSHI_GOOGLE_DRIVE_SLIDES_FOLDER_ID_PERSO', '');

      const actual = await getConfig();

      expect(actual).toHaveProperty('docsFolderId', '');
      expect(actual).toHaveProperty('slidesFolderId', '');
    },
  );

  it.each([
    {
      title: 'default account',
      input: null,
      expected: 'run google-login',
    },
    {
      title: 'named account',
      input: 'work',
      expected: 'run google-login --account work',
    },
  ])(
    'throws when the tokens file of the $title is missing',
    async ({ input, expected }) => {
      __.account = input;
      await remove(`${testDirectory}/google/tokens.json`);

      let actual = null;
      try {
        await getConfig();
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'GOOGLE_LOGIN_REQUIRED');
      expect(actual).toHaveProperty('message', expected);
    },
  );

  it('throws when client.json is missing', async () => {
    await remove(`${testDirectory}/google/client.json`);

    let actual = null;
    try {
      await getConfig();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GOOGLE_CREDENTIALS_MISSING');
  });
});
