import { attributeTools } from '../attributeTools.js';

describe('attributeTools', () => {
  it.each([
    {
      title: 'a result is attributed to the tool that was called',
      input: [
        { toolUseId: 'a', name: 'Read' },
        { toolUseId: 'a', tokens: 100 },
        { toolUseId: 'b', name: 'Bash' },
        { toolUseId: 'b', tokens: 10 },
      ],
      expected: [
        { name: 'Read', calls: 1, estimatedTokens: 100 },
        { name: 'Bash', calls: 1, estimatedTokens: 10 },
      ],
    },
    {
      title: 'the same tool_use_id seen twice counts once',
      input: [
        { toolUseId: 'a', name: 'Read' },
        { toolUseId: 'a', tokens: 100 },
        { toolUseId: 'a', name: 'Read' },
        { toolUseId: 'a', tokens: 100 },
      ],
      expected: [{ name: 'Read', calls: 1, estimatedTokens: 100 }],
    },
    {
      title: 'a result without a call goes to unknown',
      input: [{ toolUseId: 'z', tokens: 42 }],
      expected: [{ name: 'unknown', calls: 1, estimatedTokens: 42 }],
    },
    {
      title: 'a result seen before its call is still attributed',
      input: [
        { toolUseId: 'a', tokens: 7 },
        { toolUseId: 'a', name: 'Grep' },
      ],
      expected: [{ name: 'Grep', calls: 1, estimatedTokens: 7 }],
    },
    {
      title: 'a call without a result counts with zero tokens',
      input: [{ toolUseId: 'a', name: 'Edit' }],
      expected: [{ name: 'Edit', calls: 1, estimatedTokens: 0 }],
    },
    {
      title: 'rows are sorted by tokens, biggest first',
      input: [
        { toolUseId: 'a', name: 'Bash' },
        { toolUseId: 'a', tokens: 5 },
        { toolUseId: 'b', name: 'Read' },
        { toolUseId: 'b', tokens: 50 },
        { toolUseId: 'c', name: 'Bash' },
        { toolUseId: 'c', tokens: 10 },
      ],
      expected: [
        { name: 'Read', calls: 1, estimatedTokens: 50 },
        { name: 'Bash', calls: 2, estimatedTokens: 15 },
      ],
    },
  ])('$title', ({ input, expected }) => {
    const actual = attributeTools(input);
    expect(actual).toEqual(expected);
  });
});
