import path from 'node:path';
import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { checkAlignment } from '../checkAlignment.js';
import { serialize } from '../srt/index.js';

describe('checkAlignment', () => {
  let testDirectory;
  beforeEach(async () => {
    testDirectory = tmpDirectory('checkAlignment');
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  /**
   * Cue start times (seconds) with deterministic, irregular gaps
   * @param {number} seed - Same seed, same times
   * @param {number} count - Number of cues
   * @returns {number[]} Start times
   */
  function buildStarts(seed, count) {
    let state = seed;
    let current = 0;
    return _.times(count, () => {
      state = (state * 1664525 + 1013904223) % 4294967296;
      current += 1 + (state / 4294967296) * 9;
      return current;
    });
  }

  /**
   * Write an SRT file with one cue per start time
   * @param {string} name - File name
   * @param {number[]} starts - Start times, in seconds
   * @returns {Promise<string>} Path to the file
   */
  async function writeSrt(name, starts) {
    const cues = _.map(starts, (start, index) => ({
      index: index + 1,
      start: Math.round(start * 1000),
      end: Math.round(start * 1000) + 1000,
      text: 'Line',
    }));
    const filepath = path.join(testDirectory, name);
    await write(serialize(cues), filepath);
    return filepath;
  }

  it('says two identical files are aligned', async () => {
    const starts = buildStarts(1, 200);
    const reference = await writeSrt('reference.srt', starts);
    const candidate = await writeSrt('candidate.srt', starts);

    const actual = await checkAlignment(candidate, reference);

    expect(actual).toHaveProperty('level', 'aligned');
    expect(actual).toHaveProperty('ratio', 1);
    expect(actual).toHaveProperty('scale', 1);
    expect(actual.offset).toBeCloseTo(0, 1);
  });

  it('reports the offset of a constant shift', async () => {
    const starts = buildStarts(1, 200);
    const reference = await writeSrt('reference.srt', starts);
    const candidate = await writeSrt(
      'candidate.srt',
      _.map(starts, (start) => start + 30),
    );

    const actual = await checkAlignment(candidate, reference);

    expect(actual).toHaveProperty('level', 'misaligned');
    expect(actual).toHaveProperty('scale', 1);
    expect(actual.offset).toBeCloseTo(-30, 1);
  });

  it('reports the scale of a stretched file', async () => {
    const starts = buildStarts(1, 200);
    const reference = await writeSrt('reference.srt', starts);
    const candidate = await writeSrt(
      'candidate.srt',
      _.map(starts, (start) => start * 1.0427 + 5),
    );

    const actual = await checkAlignment(candidate, reference);

    expect(actual).toHaveProperty('level', 'misaligned');
    expect(actual.scale).toBeCloseTo(1 / 1.0427, 3);
  });

  const starts = buildStarts(1, 200);
  it.each([
    {
      title: 'a candidate with fewer cues but the same timings is aligned',
      candidateStarts: _.filter(starts, (_start, index) => index % 2 === 0),
      referenceStarts: starts,
      expected: 'aligned',
    },
    {
      title: 'a candidate with more cues but the same timings is aligned',
      candidateStarts: starts,
      referenceStarts: _.filter(starts, (_start, index) => index % 2 === 0),
      expected: 'aligned',
    },
    {
      title: 'two unrelated files are misaligned',
      candidateStarts: buildStarts(2, 200),
      referenceStarts: starts,
      expected: 'misaligned',
    },
    {
      title: 'a very short file is unsure',
      candidateStarts: buildStarts(1, 5),
      referenceStarts: buildStarts(1, 5),
      expected: 'unsure',
    },
  ])('$title', async ({ candidateStarts, referenceStarts, expected }) => {
    const reference = await writeSrt('reference.srt', referenceStarts);
    const candidate = await writeSrt('candidate.srt', candidateStarts);

    const actual = await checkAlignment(candidate, reference);

    expect(actual).toHaveProperty('level', expected);
  });

  it('fails on a missing file', async () => {
    const reference = await writeSrt('reference.srt', buildStarts(1, 200));
    const missing = path.join(testDirectory, 'missing.srt');

    let actual = null;
    try {
      await checkAlignment(missing, reference);
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', `Cannot find ${missing}`);
  });
});
