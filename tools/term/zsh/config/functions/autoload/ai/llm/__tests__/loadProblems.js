import { _ } from 'golgoth';
import { loadProblems } from '../__lib/loadProblems.js';

describe('loadProblems', () => {
  it('reads the JSON problem from its folder', async () => {
    const problems = await loadProblems();

    const actual = problems.find(({ name }) => name === 'json');
    expect(actual).toHaveProperty('runtime', 'node test.mjs');
    expect(actual).toHaveProperty('answerFile', 'answer.json');
    expect(actual).toHaveProperty('testCount', 7);
    expect(actual.statement).toContain('`_name`');
    expect(_.keys(actual.testFiles)).toEqual(['test.mjs']);
  });

  it('names a problem after its folder, without the order prefix', async () => {
    const problems = await loadProblems();

    const actual = problems.map(({ name }) => name);
    expect(actual).toEqual(['json', 'javascript', 'zsh', 'go']);
  });
});
