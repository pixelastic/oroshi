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

  it('calls the four Models with the same text file', async () => {
    await generateWithShadows('/tmp/prompt.md');

    const actual = __.run.mock.calls.map(([command]) => ({
      modelId: getModelId(command),
      textFile: getTextFile(command),
    }));
    const expected = [
      { modelId: 'anthropic/claude-sonnet-5-5', textFile: '/tmp/prompt.md' },
      { modelId: 'enablers/small', textFile: '/tmp/prompt.md' },
      { modelId: 'enablers/medium', textFile: '/tmp/prompt.md' },
      {
        modelId: 'anthropic/claude-haiku-5-5',
        textFile: '/tmp/prompt.md',
      },
    ];
    expect(actual).toEqual(expected);
  });

  it('declares the Model IDs as constants', () => {
    const actual = MODELS;
    const expected = [
      { name: 'sonnet', modelId: 'anthropic/claude-sonnet-5-5' },
      { name: 'small', modelId: 'enablers/small' },
      { name: 'medium', modelId: 'enablers/medium' },
      { name: 'haiku', modelId: 'anthropic/claude-haiku-5-5' },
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
      {
        name: 'haiku',
        modelId: 'anthropic/claude-haiku-5-5',
        status: 'ok',
        durationMs: expect.any(Number),
        output: 'output of anthropic/claude-haiku-5-5',
      },
    ]);
  });

  it('captures a failing shadow with status error and an empty output', async () => {
    __.run.mockImplementation(async (command) => {
      if (getModelId(command) === 'enablers/small') {
        throw new Error('boom');
      }
      return { stdout: `output of ${getModelId(command)}` };
    });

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
        status: 'error',
        durationMs: expect.any(Number),
        output: '',
      },
      {
        name: 'medium',
        modelId: 'enablers/medium',
        status: 'ok',
        durationMs: expect.any(Number),
        output: 'output of enablers/medium',
      },
      {
        name: 'haiku',
        modelId: 'anthropic/claude-haiku-5-5',
        status: 'ok',
        durationMs: expect.any(Number),
        output: 'output of anthropic/claude-haiku-5-5',
      },
    ]);
  });

  describe('when Sonnet fails', () => {
    const sonnetError = new Error('sonnet down');

    beforeEach(() => {
      __.run.mockImplementation(async (command) => {
        if (getModelId(command) === 'anthropic/claude-sonnet-5-5') {
          throw sonnetError;
        }
        return { stdout: `output of ${getModelId(command)}` };
      });
    });

    it('reports status error, an empty output and the error instead of throwing', async () => {
      const actual = await generateWithShadows('/tmp/prompt.md');

      expect(actual).toHaveProperty('0', {
        name: 'sonnet',
        modelId: 'anthropic/claude-sonnet-5-5',
        status: 'error',
        durationMs: expect.any(Number),
        output: '',
        error: sonnetError,
      });
    });

    it('still returns the shadows', async () => {
      const actual = await generateWithShadows('/tmp/prompt.md');

      expect(actual[1]).toHaveProperty('status', 'ok');
      expect(actual[2]).toHaveProperty('status', 'ok');
      expect(actual[3]).toHaveProperty('status', 'ok');
    });
  });

  describe('timeout', () => {
    /**
     * Fake a call that never ends, and rejects once its signal is aborted
     * @param {string} slowModelId - Model whose call hangs
     * @returns {object} Signals received per Model ID
     */
    const hangOn = (slowModelId) => {
      const signals = {};
      __.run.mockImplementation((command, options) => {
        const modelId = getModelId(command);
        signals[modelId] = options.cancelSignal;
        if (modelId !== slowModelId) {
          return { stdout: `output of ${modelId}` };
        }
        return new Promise((resolve, reject) => {
          options.cancelSignal?.addEventListener('abort', () =>
            reject(new Error('aborted')),
          );
        });
      });
      return signals;
    };

    beforeEach(() => {
      vi.useFakeTimers();
    });
    afterEach(() => {
      vi.useRealTimers();
    });

    it('records status timeout and an empty output for a shadow past 60 seconds', async () => {
      hangOn('enablers/medium');

      const pending = generateWithShadows('/tmp/prompt.md');
      await vi.advanceTimersByTimeAsync(60000);
      const actual = await pending;

      expect(actual).toHaveProperty('2', {
        name: 'medium',
        modelId: 'enablers/medium',
        status: 'timeout',
        durationMs: 60000,
        output: '',
      });
      expect(actual[0]).toHaveProperty('status', 'ok');
      expect(actual[1]).toHaveProperty('status', 'ok');
    });

    it('records status timeout for Haiku without affecting the others', async () => {
      hangOn('anthropic/claude-haiku-5-5');

      const pending = generateWithShadows('/tmp/prompt.md');
      await vi.advanceTimersByTimeAsync(60000);
      const actual = await pending;

      expect(actual).toHaveProperty('3', {
        name: 'haiku',
        modelId: 'anthropic/claude-haiku-5-5',
        status: 'timeout',
        durationMs: 60000,
        output: '',
      });
      expect(actual[0]).toHaveProperty('status', 'ok');
      expect(actual[1]).toHaveProperty('status', 'ok');
      expect(actual[2]).toHaveProperty('status', 'ok');
    });

    it('stops the timed-out shadow', async () => {
      const signals = hangOn('enablers/medium');

      const pending = generateWithShadows('/tmp/prompt.md');
      await vi.advanceTimersByTimeAsync(60000);
      await pending;

      expect(signals).toHaveProperty('enablers/medium.aborted', true);
      expect(signals).toHaveProperty('enablers/small.aborted', false);
    });

    it('does not apply the timeout to Sonnet', async () => {
      const signals = hangOn('anthropic/claude-sonnet-5-5');

      let settled = false;
      const pending = generateWithShadows('/tmp/prompt.md').then(() => {
        settled = true;
      });
      await vi.advanceTimersByTimeAsync(120000);

      expect(settled).toEqual(false);
      expect(signals['anthropic/claude-sonnet-5-5']).toBeUndefined();
      pending.catch(() => {});
    });
  });

  it('runs the four calls in parallel, not one after the other', async () => {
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

    expect(maxRunning).toEqual(4);
  });
});
