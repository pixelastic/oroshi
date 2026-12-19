import { parseModelPath } from '../__lib/parseModelPath.js';

describe('parseModelPath', () => {
  it.each([
    {
      path: 'groq/llama',
      expected: { providerName: 'groq', model: 'llama' },
    },
    {
      path: 'together/openai/gpt-oss-120b',
      expected: { providerName: 'together', model: 'openai/gpt-oss-120b' },
    },
    { path: 'small', expected: { providerName: 'small', model: '' } },
  ])('splits $path on the first slash only', ({ path, expected }) => {
    const actual = parseModelPath(path);

    expect(actual).toEqual(expected);
  });
});
