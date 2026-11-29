import path from 'node:path';
import { read, remove, tmpDirectory, write } from 'firost';
import { delaySrt } from '../delaySrt.js';

describe('delaySrt', () => {
  let testDirectory;
  let filepath;
  beforeEach(async () => {
    testDirectory = tmpDirectory('delaySrt');
    filepath = path.join(testDirectory, 'a.srt');
    await write('1\n00:00:01,000 --> 00:00:02,000\nA\n', filepath);
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it.each([
    { title: 'positive', delay: 1.5, timing: '00:00:02,500 --> 00:00:03,500' },
    {
      title: 'negative',
      delay: -0.25,
      timing: '00:00:00,750 --> 00:00:01,750',
    },
  ])('rewrites the file with a $title delay', async ({ delay, timing }) => {
    await delaySrt(filepath, delay);

    // firost read() trims the trailing newline
    const actual = await read(filepath);
    expect(actual).toEqual(`1\n${timing}\nA`);
  });

  it('fails on a missing file', async () => {
    const missing = path.join(testDirectory, 'missing.srt');

    let actual = null;
    try {
      await delaySrt(missing, 1);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', `Cannot find ${missing}`);
  });
});
