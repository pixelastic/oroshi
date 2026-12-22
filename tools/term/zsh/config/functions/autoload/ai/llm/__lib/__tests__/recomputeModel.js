import { _ } from 'golgoth';
import { __, recomputeModel } from '../recomputeModel.js';

describe('recomputeModel', () => {
  const price = { perMillionTokens: { input: 1, output: 4 } };
  const record = {
    problem: 'json',
    attempt: 1,
    passed: 7,
    total: 7,
    timedOut: false,
    truncated: false,
    durationMs: 10000,
    inputTokens: 1000,
    outputTokens: 500,
    hiddenTokens: null,
  };
  const measures = { quality: 1, reliability: 1, speed: 10, cost: 0.003 };
  const run = (path = 'together/openai/gpt-oss-120b') =>
    recomputeModel({ path, catalogPath: '/catalog.jsonc' });

  beforeEach(() => {
    vi.spyOn(__, 'findCatalogModel').mockReturnValue({
      providerName: 'together',
      model: 'openai/gpt-oss-120b',
      price,
    });
    vi.spyOn(__, 'loadRuns').mockReturnValue({
      fingerprint: '0123456789abcdef',
      price: { perMillionTokens: { input: 9, output: 9 } },
      runs: [record],
    });
    vi.spyOn(__, 'computeBenchmarkStats').mockReturnValue(measures);
    vi.spyOn(__, 'computeBenchmarkFingerprint').mockReturnValue('current');
    vi.spyOn(__, 'updateCatalog').mockReturnValue(undefined);
  });

  it('computes the measures of the saved runs with the price of the Catalog', async () => {
    const actual = await run();

    expect(actual).toEqual(measures);
    expect(__.loadRuns).toHaveBeenCalledWith({
      providerName: 'together',
      model: 'openai/gpt-oss-120b',
      catalogPath: '/catalog.jsonc',
    });
    expect(__.computeBenchmarkStats).toHaveBeenCalledWith(
      [
        {
          problem: 'json',
          attempt: 1,
          passed: 7,
          total: 7,
          timedOut: false,
          truncated: false,
          stats: {
            durationMs: 10000,
            inputTokens: 1000,
            outputTokens: 500,
            hiddenTokens: null,
          },
        },
      ],
      price,
    );
  });

  it('gives no stats to a call that had no reply', async () => {
    __.loadRuns.mockReturnValue({
      fingerprint: '0123456789abcdef',
      runs: [
        { ...record, timedOut: true, durationMs: null, inputTokens: null },
      ],
    });

    await run();

    const [runs] = __.computeBenchmarkStats.mock.calls[0];
    expect(runs[0]).toHaveProperty('stats', null);
  });

  it('reads an old run file that has no real stats for a cut-off call', async () => {
    __.loadRuns.mockReturnValue({
      fingerprint: '0123456789abcdef',
      runs: [
        {
          problem: 'json',
          attempt: 1,
          passed: 0,
          total: 7,
          timedOut: false,
          truncated: true,
          durationMs: null,
          inputTokens: null,
          outputTokens: null,
          hiddenTokens: null,
        },
      ],
    });

    await run();

    const [runs] = __.computeBenchmarkStats.mock.calls[0];
    expect(runs[0]).toHaveProperty('truncated', true);
    expect(runs[0]).toHaveProperty('stats', null);
  });

  it('reads an old run file that has no truncated flag', async () => {
    const old = _.omit(record, 'truncated');
    __.loadRuns.mockReturnValue({
      fingerprint: '0123456789abcdef',
      runs: [old],
    });

    const actual = await run();

    expect(actual).toEqual(measures);
    const [runs] = __.computeBenchmarkStats.mock.calls[0];
    expect(runs[0].truncated).toBeUndefined();
  });

  it('writes the measures with the fingerprint of the run file, and compares hidden on the current one', async () => {
    await run();

    expect(__.updateCatalog).toHaveBeenCalledWith({
      providerName: 'together',
      model: 'openai/gpt-oss-120b',
      measures,
      fingerprint: '0123456789abcdef',
      currentFingerprint: 'current',
      filepath: '/catalog.jsonc',
    });
  });

  it('fails with a message when the Model has no run file', async () => {
    __.loadRuns.mockReturnValue(undefined);

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'together/openai/gpt-oss-120b has no run file, benchmark it with llm-model-benchmark together/openai/gpt-oss-120b',
    );
    expect(__.updateCatalog).not.toHaveBeenCalled();
  });

  it('fails when the Model is not in the Catalog', async () => {
    __.findCatalogModel.mockImplementation(() => {
      throw new Error('Unknown model');
    });

    let actual = null;
    try {
      await run();
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Unknown model');
    expect(__.loadRuns).not.toHaveBeenCalled();
  });
});
