import {
  MODELS,
  __,
  generateWithShadows,
} from '../__lib/generateWithShadows.js';

describe('generateWithShadows', () => {
  /**
   * @param {string[]} command - Command passed to run
   * @returns {string} Model ID given to --modelId
   */
  const getModelId = (command) => command[command.indexOf('--modelId') + 1];

  /**
   * @param {string[]} command - Command passed to run
   * @returns {string} Path given to --text-file
   */
  const getTextFile = (command) => command[command.indexOf('--text-file') + 1];

  beforeEach(() => {
    vi.spyOn(__, 'run').mockImplementation(async (command) => ({
      stdout: `output of ${getModelId(command)}`,
    }));
  });

  it('calls the three Models with the same text file', async () => {
    await generateWithShadows('/tmp/prompt.md');

    const actual = __.run.mock.calls.map(([command]) => ({
      modelId: getModelId(command),
      textFile: getTextFile(command),
    }));
    const expected = [
      { modelId: 'anthropic/claude-sonnet-5-5', textFile: '/tmp/prompt.md' },
      { modelId: 'enablers/small', textFile: '/tmp/prompt.md' },
      { modelId: 'enablers/medium', textFile: '/tmp/prompt.md' },
    ];
    expect(actual).toEqual(expected);
  });

  it('declares the Model IDs as constants', () => {
    const actual = MODELS;
    const expected = [
      { name: 'sonnet', modelId: 'anthropic/claude-sonnet-5-5' },
      { name: 'small', modelId: 'enablers/small' },
      { name: 'medium', modelId: 'enablers/medium' },
    ];
    expect(actual).toEqual(expected);
  });

  it('returns an output and a numeric duration for each Model', async () => {
    const actual = await generateWithShadows('/tmp/prompt.md');

    expect(actual).toEqual([
      {
        name: 'sonnet',
        modelId: 'anthropic/claude-sonnet-5-5',
        status: 'ok',
        durationMs: expect.any(Number),
        output: 'output of anthropic/claude-sonnet-5-5',
      },
      {
        name: 'small',
        modelId: 'enablers/small',
        status: 'ok',
        durationMs: expect.any(Number),
        output: 'output of enablers/small',
      },
      {
        name: 'medium',
        modelId: 'enablers/medium',
        status: 'ok',
        durationMs: expect.any(Number),
        output: 'output of enablers/medium',
      },
    ]);
  });

  it('runs the three calls in parallel, not one after the other', async () => {
    let running = 0;
    let maxRunning = 0;
    __.run.mockImplementation(async () => {
      running += 1;
      maxRunning = Math.max(maxRunning, running);
      await new Promise((resolve) => setTimeout(resolve, 20));
      running -= 1;
      return { stdout: 'output' };
    });

    await generateWithShadows('/tmp/prompt.md');

    expect(maxRunning).toEqual(3);
  });
});
