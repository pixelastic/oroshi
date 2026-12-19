import { _ } from 'golgoth';
import { loadRiggedPairs } from '../__lib/loadRiggedPairs.js';

describe('loadRiggedPairs', () => {
  let pairs;
  beforeAll(async () => {
    pairs = await loadRiggedPairs();
  });

  it('holds about ten pairs', () => {
    expect(pairs.length).toBeGreaterThanOrEqual(8);
    expect(pairs.length).toBeLessThanOrEqual(12);
  });

  it('gives each pair an id, a diff, a good message and a bad message', () => {
    _.each(pairs, (pair) => {
      expect(_.chain(pair).keys().sort().value()).toEqual([
        'bad',
        'diff',
        'good',
        'id',
      ]);
      expect(pair.id).toMatch(/^\d{2}-/);
      _.each(['diff', 'good', 'bad'], (key) => {
        expect(_.trim(pair[key])).not.toEqual('');
      });
    });
  });

  it('never gives a pair the same good and bad message', () => {
    _.each(pairs, ({ good, bad }) => {
      expect(good).not.toEqual(bad);
    });
  });

  it('never lists two pairs with the same id', () => {
    const actual = _.chain(pairs).map('id').uniq().value();
    expect(actual).toHaveLength(pairs.length);
  });

  it('trims the messages', () => {
    _.each(pairs, ({ good, bad }) => {
      expect(good).toEqual(_.trim(good));
      expect(bad).toEqual(_.trim(bad));
    });
  });

  it('writes the pairs in English, with no French accent', () => {
    _.each(pairs, ({ diff, good, bad }) => {
      expect(`${diff}${good}${bad}`).not.toMatch(/[éèêàçùôî]/i);
    });
  });
});
