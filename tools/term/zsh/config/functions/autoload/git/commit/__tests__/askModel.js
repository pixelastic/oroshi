import { MODEL_ID, __, askModel } from '../__lib/askModel.js';

describe('askModel', () => {
  beforeEach(() => {
    vi.spyOn(__, 'run').mockReturnValue({ stdout: 'raw output' });
    vi.spyOn(__, 'read').mockReturnValue('prompt and diff');
  });

  it('uses the medium alias', () => {
    expect(MODEL_ID).toEqual('medium');
  });

  it('runs llm-prompt with the model and the file content on stdin', async () => {
    await askModel('/tmp/prompt.md');

    expect(__.read).toHaveBeenCalledWith('/tmp/prompt.md');
    expect(__.run).toHaveBeenCalledTimes(1);
    expect(__.run).toHaveBeenCalledWith(
      ['bin-zsh', 'llm-prompt', '--model', 'medium'],
      { stdout: false, input: 'prompt and diff' },
    );
  });

  it('returns the raw output', async () => {
    const actual = await askModel('/tmp/prompt.md');

    expect(actual).toEqual('raw output');
  });

  it('throws the error of the command', async () => {
    const commandError = new Error('model down');
    __.run.mockImplementation(() => {
      throw commandError;
    });

    let actual = null;
    try {
      await askModel('/tmp/prompt.md');
    } catch (error) {
      actual = error;
    }

    expect(actual).toBe(commandError);
  });
});
