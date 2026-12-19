import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { read } from 'firost';
import { redactSecrets } from '../../../git/commit/__lib/redactSecrets.js';
import { loadCommitFixtures } from '../__lib/loadCommitFixtures.js';

const PROMPT_PATH = fileURLToPath(
  new URL('../__data/commit-fixtures/prompt.txt', import.meta.url),
);
const SMALL_MAX_LENGTH = 3000;
const MEDIUM_MAX_LENGTH = 9000;

describe('loadCommitFixtures', () => {
  let fixtures;
  beforeAll(async () => {
    fixtures = await loadCommitFixtures();
  });

  it('loads exactly 10 fixtures', () => {
    expect(fixtures).toHaveLength(10);
  });

  it('gives each fixture an id, an input and a reference message', () => {
    _.each(fixtures, (fixture) => {
      expect(fixture.id).toMatch(/^\d{2}-/);
      expect(_.trim(fixture.input)).not.toEqual('');
      expect(_.trim(fixture.reference)).not.toEqual('');
    });
  });

  it('never lists two fixtures with the same id', () => {
    const actual = _.chain(fixtures).map('id').uniq().value();
    expect(actual).toHaveLength(10);
  });

  it('holds a reference message with no front matter', () => {
    _.each(fixtures, ({ reference }) => {
      expect(reference).not.toMatch(/^---/);
      expect(reference).not.toMatch(/^(model|status|duration_ms):/m);
    });
  });

  it('covers small, medium and large sizes in the planned proportions', () => {
    const actual = _.chain(fixtures)
      .map(({ input }) => {
        if (input.length < SMALL_MAX_LENGTH) {
          return 'small';
        }
        return input.length < MEDIUM_MAX_LENGTH ? 'medium' : 'large';
      })
      .countBy()
      .value();
    expect(actual).toEqual({ small: 3, medium: 4, large: 3 });
  });

  describe('secrets', () => {
    it.each([
      { title: 'a long token', pattern: /[a-zA-Z0-9_-]{32,}/ },
      { title: 'an e-mail address', pattern: /[\w.+-]+@[\w-]+\.[a-z]{2,}/i },
      {
        title: 'a key with a known prefix',
        pattern: /\b(sk-|ghp_|gho_|xox[abp]-|AKIA|gsk_)[\w-]{8,}/,
      },
      { title: 'a private key', pattern: /-----BEGIN [A-Z ]*PRIVATE KEY/ },
    ])('finds no $title in any fixture input', ({ pattern }) => {
      const actual = _.chain(fixtures)
        .map(({ input }) =>
          _.chain(input).split('\n').reject(isDiffMeta).value(),
        )
        .flatten()
        .filter((line) => pattern.test(line))
        .value();
      expect(actual).toEqual([]);
    });

    it('is left unchanged by the secret redaction of the commit workflow', () => {
      _.each(fixtures, ({ id, input }) => {
        expect({ id, input: redactSecrets(input) }).toEqual({ id, input });
      });
    });
  });

  it('keeps the frozen commit prompt at the start of each input', async () => {
    const prompt = await read(PROMPT_PATH);
    _.each(fixtures, ({ input }) => {
      expect(input.startsWith(prompt)).toEqual(true);
    });
  });
});

/**
 * Tell if a line is diff metadata, where paths may be long
 * @param {string} line - Line of a diff
 * @returns {boolean} True for a diff header line
 */
function isDiffMeta(line) {
  return _.some(['diff --git ', '--- ', '+++ ', '@@', 'index '], (prefix) =>
    _.startsWith(line, prefix),
  );
}
