import { __, benchmarkModel } from '../__lib/benchmarkModel.js';

describe('benchmarkModel', () => {
  const price = { perMillionTokens: { input: 1, output: 4 } };
  const problems = [{ name: 'json' }];
  const runs = [{ problem: 'json', passed: 7, total: 7 }];
  const measures = { quality: 100, speed: 50, cost: 0.003 };
  const onProgress = () => {};
  beforeEach(() => {
    vi.spyOn(__, 'findCatalogModel').mockReturnValue({
      providerName: 'together',
      model: 'openai/gpt-oss-120b',
      price,
    });
    vi.spyOn(__, 'loadProblems').mockReturnValue(problems);
    vi.spyOn(__, 'runBenchmark').mockReturnValue(runs);
    vi.spyOn(__, 'computeBenchmarkStats').mockReturnValue(measures);
    vi.spyOn(__, 'updateCatalog').mockReturnValue(undefined);
  });
  const run = (path = 'together/openai/gpt-oss-120b') =>
    benchmarkModel({
      path,
      catalogPath: '/catalog.jsonc',
      attempts: 3,
      timeoutMs: 1000,
      onProgress,
    });

  it('runs the problems, then writes the measures of the Model in the Catalog', async () => {
    const actual = await run();

    expect(actual).toEqual(measures);
    expect(__.findCatalogModel).toHaveBeenCalledWith({
      path: 'together/openai/gpt-oss-120b',
      catalogPath: '/catalog.jsonc',
    });
    expect(__.runBenchmark).toHaveBeenCalledWith({
      path: 'together/openai/gpt-oss-120b',
      problems,
      attempts: 3,
      timeoutMs: 1000,
      onProgress,
    });
    expect(__.computeBenchmarkStats).toHaveBeenCalledWith(runs, price);
    expect(__.updateCatalog).toHaveBeenCalledWith({
      providerName: 'together',
      model: 'openai/gpt-oss-120b',
      measures,
      filepath: '/catalog.jsonc',
    });
  });

  it('stops before any call when the Model is not in the Catalog', async () => {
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
    expect(__.runBenchmark).not.toHaveBeenCalled();
  });
});
