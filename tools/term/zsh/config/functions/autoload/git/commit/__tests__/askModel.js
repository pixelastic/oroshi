import { MODEL_ID, __, askModel } from '../__lib/askModel.js';

describe('askModel', () => {
  beforeEach(() => {
    vi.spyOn(__, 'run').mockReturnValue({ stdout: 'raw output' });
  });

  it('uses enablers/medium', () => {
    expect(MODEL_ID).toEqual('enablers/medium');
  });

  it('runs the enablers prompt command with the model and the text file', async () => {
    await askModel('/tmp/prompt.md');

    expect(__.run).toHaveBeenCalledTimes(1);
    expect(__.run).toHaveBeenCalledWith(
      [
        'bin-zsh',
        'enablers-model-prompt',
        '--modelId',
        'enablers/medium',
        '--text-file',
        '/tmp/prompt.md',
      ],
      { stdout: false },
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
