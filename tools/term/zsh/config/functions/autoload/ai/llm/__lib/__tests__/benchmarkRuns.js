import { exists, readJson, remove, tmpDirectory } from 'firost';
import { loadRuns, saveRuns } from '../benchmarkRuns.js';

describe('benchmarkRuns', () => {
  let testDirectory;
  let catalogPath;
  const perMillionTokens = { input: 1, output: 4, cachedInput: null };
  const runs = [
    {
      problem: 'json',
      attempt: 1,
      passed: 7,
      total: 7,
      timedOut: false,
      truncated: false,
      stats: {
        model: 'groq/test-model',
        durationMs: 10000,
        inputTokens: 1000,
        outputTokens: 500,
        hiddenTokens: 120,
        cost: 0.003,
      },
    },
    {
      problem: 'json',
      attempt: 2,
      passed: 0,
      total: 7,
      timedOut: true,
      truncated: false,
      stats: null,
    },
  ];
  const save = (overrides = {}) =>
    saveRuns({
      providerName: 'groq',
      model: 'openai/test-model',
      runs,
      price: { perMillionTokens },
      fingerprint: '0123456789abcdef',
      catalogPath,
      ...overrides,
    });
  const load = (overrides = {}) =>
    loadRuns({
      providerName: 'groq',
      model: 'openai/test-model',
      catalogPath,
      ...overrides,
    });

  beforeEach(() => {
    testDirectory = tmpDirectory('benchmarkRuns');
    catalogPath = `${testDirectory}/models.jsonc`;
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it('writes one file per Model, grouped by Provider', async () => {
    await save();

    const actual = await exists(
      `${testDirectory}/benchmark-runs/groq/openai/test-model.json`,
    );
    expect(actual).toEqual(true);
  });

  it('reads back what it saved', async () => {
    await save();

    const actual = await load();

    expect(actual).toEqual({
      date: expect.stringMatching(/^\d{4}-\d{2}-\d{2}T/),
      fingerprint: '0123456789abcdef',
      price: { perMillionTokens },
      runs: [
        {
          problem: 'json',
          attempt: 1,
          passed: 7,
          total: 7,
          timedOut: false,
          truncated: false,
          durationMs: 10000,
          inputTokens: 1000,
          outputTokens: 500,
          hiddenTokens: 120,
        },
        {
          problem: 'json',
          attempt: 2,
          passed: 0,
          total: 7,
          timedOut: true,
          truncated: false,
          durationMs: null,
          inputTokens: null,
          outputTokens: null,
          hiddenTokens: null,
        },
      ],
    });
  });

  it('writes the file as JSON', async () => {
    await save();

    const actual = await readJson(
      `${testDirectory}/benchmark-runs/groq/openai/test-model.json`,
    );

    expect(actual).toHaveProperty('price', { perMillionTokens });
  });

  it('leaves out the fingerprint when there is none', async () => {
    await save({ fingerprint: undefined });

    const actual = await load();

    expect(actual).not.toHaveProperty('fingerprint');
  });

  it('replaces the first run with the second for the same Model', async () => {
    await save();
    await save({ runs: [runs[1]], fingerprint: 'fedcba9876543210' });

    const actual = await load();

    expect(actual).toHaveProperty('fingerprint', 'fedcba9876543210');
    expect(actual.runs).toHaveLength(1);
  });

  it('returns nothing for a Model with no run file', async () => {
    const actual = await load();

    expect(actual).toBeUndefined();
  });
});
