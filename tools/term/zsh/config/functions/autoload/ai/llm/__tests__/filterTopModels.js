import { filterTopModels } from '../__lib/filterTopModels.js';

describe('filterTopModels', () => {
  const makeRow = (name, values = {}, alias = name) => ({
    alias,
    providerName: 'p',
    model: name,
    price: { input: values.input ?? null, output: values.output ?? null },
    quality: values.quality ?? null,
    speed: values.speed ?? null,
  });
  const names = (rows) => rows.map((row) => row.model);

  it('keeps the 5 cheapest input prices', () => {
    const rows = [1, 2, 3, 4, 5, 6].map((n) => makeRow(`m${n}`, { input: n }));
    const actual = names(filterTopModels(rows));
    expect(actual).toEqual(['m1', 'm2', 'm3', 'm4', 'm5']);
  });
  it('keeps the 5 highest qualities', () => {
    const rows = [1, 2, 3, 4, 5, 6].map((n) =>
      makeRow(`m${n}`, { quality: n }),
    );
    const actual = names(filterTopModels(rows));
    expect(actual).toContain('m6');
    expect(actual).not.toContain('m1');
  });
  it('keeps a tie with the 5th value', () => {
    const rows = [1, 2, 3, 4, 5, 5].map((n, i) =>
      makeRow(`m${i}`, { speed: 10 - n }),
    );
    expect(filterTopModels(rows)).toHaveLength(6);
  });
  it('never ranks a missing value', () => {
    const rows = [makeRow('a', { quality: 5 }), makeRow('b')];
    rows[1].price = null;
    expect(names(filterTopModels(rows))).toEqual(['a']);
  });
  it('keeps every alias of a ranked model', () => {
    const rows = [makeRow('a', { quality: 5 }, 'x'), makeRow('a', {}, 'y')];
    expect(filterTopModels(rows)).toHaveLength(2);
  });
});
