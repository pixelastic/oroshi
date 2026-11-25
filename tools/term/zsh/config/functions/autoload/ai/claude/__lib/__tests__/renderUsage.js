import { _, chalk } from 'golgoth';
import { renderUsage } from '../renderUsage.js';

describe('renderUsage', () => {
  const summary = {
    scope: 'session',
    id: 'abc-123',
    input: 11,
    output: 22,
    cacheRead: 3030,
    cacheWrite: 44,
  };
  const ansiPattern = new RegExp(String.raw`\u001B\[[\d;]*m`, 'g');
  let initialLevel;

  beforeEach(() => {
    initialLevel = chalk.level;
    chalk.level = 1;
  });
  afterEach(() => {
    chalk.level = initialLevel;
  });

  /**
   * Remove color codes from a text
   * @param {string} text - Text to clean
   * @returns {string} Text without color codes
   */
  function stripColors(text) {
    return text.replaceAll(ansiPattern, '');
  }

  describe('json', () => {
    it('outputs the four token fields and the scope', () => {
      const actual = JSON.parse(renderUsage(summary, 'json'));
      const expected = {
        scope: 'session',
        id: 'abc-123',
        input: 11,
        output: 22,
        cacheRead: 3030,
        cacheWrite: 44,
      };
      expect(actual).toEqual(expected);
    });

    it('never contains color codes', () => {
      const actual = renderUsage(summary, 'json');
      expect(actual).toEqual(stripColors(actual));
    });
  });

  describe('table', () => {
    it('shows one aligned row per token type', () => {
      const actual = stripColors(renderUsage(summary, 'table'));
      const expected = [
        'input          11',
        'output         22',
        'cacheRead   3,030',
        'cacheWrite     44',
      ].join('\n');
      expect(actual).toEqual(expected);
    });

    it('gives each token type its own color', () => {
      const lines = renderUsage(summary, 'table').split('\n');
      const actual = _.chain(lines)
        .map((line) => line.match(ansiPattern)[0])
        .uniq()
        .value();
      expect(actual).toHaveLength(4);
    });

    it('has no color codes when colors are unsupported', () => {
      chalk.level = 0;
      const actual = renderUsage(summary, 'table');
      expect(actual).toEqual(stripColors(actual));
    });
  });

  describe('tools', () => {
    const withTools = {
      ...summary,
      tools: [
        { name: 'Read', calls: 12, estimatedTokens: 123456 },
        { name: 'Bash', calls: 3, estimatedTokens: 789 },
      ],
    };

    it('adds an estimated section to the table', () => {
      const actual = stripColors(renderUsage(withTools, 'table'));
      const expected = [
        'input          11',
        'output         22',
        'cacheRead   3,030',
        'cacheWrite     44',
        '',
        'tools (estimated tokens)',
        'Read  12  123,456',
        'Bash   3      789',
      ].join('\n');
      expect(actual).toEqual(expected);
    });

    it('has no tool section without tools', () => {
      const actual = stripColors(renderUsage(summary, 'table'));
      expect(actual).not.toContain('tools');
    });

    it('adds tool rows to the JSON', () => {
      const actual = JSON.parse(renderUsage(withTools, 'json')).tools;
      const expected = [
        { name: 'Read', calls: 12, estimatedTokens: 123456 },
        { name: 'Bash', calls: 3, estimatedTokens: 789 },
      ];
      expect(actual).toEqual(expected);
    });

    it('has no tools field in the JSON without tools', () => {
      const actual = JSON.parse(renderUsage(summary, 'json'));
      expect(actual).not.toHaveProperty('tools');
    });
  });

  describe('consistency', () => {
    it('shows the same totals in the table and in the JSON', () => {
      const json = JSON.parse(renderUsage(summary, 'json'));
      const table = stripColors(renderUsage(summary, 'table'));
      const actual = _.chain(table.split('\n'))
        .map((line) => line.trim().split(/\s+/))
        .fromPairs()
        .mapValues((value) => Number(value.replaceAll(',', '')))
        .value();
      const expected = _.pick(json, [
        'input',
        'output',
        'cacheRead',
        'cacheWrite',
      ]);
      expect(actual).toEqual(expected);
    });
  });
});
