import { renameTabTitle } from '../__lib/renameTabTitle.js';

describe('renameTabTitle', () => {
  it.each([
    {
      title: 'replaces only the display name',
      current: 'old▮sidequest:abc/slug',
      answer: 'new',
      expected: 'new▮sidequest:abc/slug',
    },
    {
      title: 'keeps the metadata unchanged',
      current: 'old▮worker:123/fix-it',
      answer: 'other name',
      expected: 'other name▮worker:123/fix-it',
    },
    {
      title: 'splits on the first marker only',
      current: 'old▮tangent:1/a▮b',
      answer: 'new',
      expected: 'new▮tangent:1/a▮b',
    },
    {
      title: 'uses the answer as the whole title of a plain tab',
      current: 'old',
      answer: 'new',
      expected: 'new',
    },
    {
      title: 'trims the answer',
      current: 'old▮worker:1/a',
      answer: '  new  ',
      expected: 'new▮worker:1/a',
    },
    {
      title: 'returns the old title on an empty answer',
      current: 'old▮worker:1/a',
      answer: '',
      expected: 'old▮worker:1/a',
    },
    {
      title: 'returns the old title on a spaces-only answer',
      current: 'old▮worker:1/a',
      answer: '   ',
      expected: 'old▮worker:1/a',
    },
  ])('$title', ({ current, answer, expected }) => {
    const actual = renameTabTitle(current, answer);
    expect(actual).toEqual(expected);
  });
});
