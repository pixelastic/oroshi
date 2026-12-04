import { __, popupSidequest } from '../__lib/popupSidequest.js';

describe('popupSidequest', () => {
  let startedIn;
  beforeEach(() => {
    startedIn = null;
    vi.spyOn(__, 'run').mockImplementation(() => {
      startedIn = process.cwd();
      return {};
    });
    vi.spyOn(__, 'popupPrompt');
  });

  describe('a request is given', () => {
    beforeEach(() => {
      __.popupPrompt.mockReturnValue('fix the login bug');
    });

    it('starts claude with the sidequest prompt and its options', async () => {
      await popupSidequest();

      expect(__.run).toHaveBeenCalledWith(
        [
          'claude',
          '-p',
          '/sidequest fix the login bug',
          '--model',
          'claude-sonnet-5-5',
          '--effort',
          'low',
          '--no-session-persistence',
          '--allowedTools',
          'Bash(sidequest:*)',
        ],
        expect.anything(),
      );
    });

    it('does not pass --bare', async () => {
      await popupSidequest();

      const [command] = __.run.mock.calls[0];
      expect(command).not.toContain('--bare');
    });

    it('starts the call in the current working directory', async () => {
      await popupSidequest();

      const [, options] = __.run.mock.calls[0];
      expect(options).not.toHaveProperty('pwd');
      expect(startedIn).toEqual(process.cwd());
    });

    it('starts the call detached', async () => {
      await popupSidequest();

      expect(__.run).toHaveBeenCalledWith(
        expect.anything(),
        expect.objectContaining({ detached: true }),
      );
    });

    it('returns true without waiting for the call to end', async () => {
      let ended = false;
      __.run.mockImplementation(
        () =>
          new Promise((resolve) => {
            setTimeout(() => {
              ended = true;
              resolve({});
            }, 200);
          }),
      );

      const actual = await popupSidequest();

      expect(actual).toEqual(true);
      expect(ended).toEqual(false);
    });
  });

  describe('no request is given', () => {
    it.each([
      { title: 'the answer is empty', answer: '' },
      { title: 'the user cancels with Ctrl-C', answer: null },
    ])('launches nothing when $title', async ({ answer }) => {
      __.popupPrompt.mockReturnValue(answer);

      const actual = await popupSidequest();

      expect(actual).toEqual(false);
      expect(__.run).not.toHaveBeenCalled();
    });
  });
});
