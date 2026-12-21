import { remove, tmpDirectory, write } from 'firost';
import { computeBenchmarkFingerprint } from '../computeBenchmarkFingerprint.js';

describe('computeBenchmarkFingerprint', () => {
  let testDirectory;
  beforeEach(async () => {
    testDirectory = tmpDirectory('llm/computeBenchmarkFingerprint');
    await write('Parse a JSON', `${testDirectory}/01-json/statement.md`);
    await write('assert(1)', `${testDirectory}/01-json/test.mjs`);
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it('gives the same fingerprint to the same problems and attempts', async () => {
    const first = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });
    const second = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });

    expect(first).toMatch(/^[0-9a-f]{16}$/);
    expect(second).toEqual(first);
  });

  it('gives another fingerprint when a problem file changes', async () => {
    const before = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });
    await write('assert(2)', `${testDirectory}/01-json/test.mjs`);

    const actual = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });

    expect(actual).not.toEqual(before);
  });

  it('gives another fingerprint when a problem file is added', async () => {
    const before = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });
    await write('{}', `${testDirectory}/01-json/problem.json`);

    const actual = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });

    expect(actual).not.toEqual(before);
  });

  it('gives another fingerprint when a file moves to another problem', async () => {
    const before = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });
    await remove(`${testDirectory}/01-json/test.mjs`);
    await write('assert(1)', `${testDirectory}/02-zsh/test.mjs`);

    const actual = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });

    expect(actual).not.toEqual(before);
  });

  it('gives another fingerprint when the attempt count changes', async () => {
    const before = await computeBenchmarkFingerprint({
      attempts: 3,
      directory: testDirectory,
    });

    const actual = await computeBenchmarkFingerprint({
      attempts: 5,
      directory: testDirectory,
    });

    expect(actual).not.toEqual(before);
  });

  it('reads the real problems by default', async () => {
    const actual = await computeBenchmarkFingerprint({ attempts: 3 });

    expect(actual).toMatch(/^[0-9a-f]{16}$/);
  });
});
