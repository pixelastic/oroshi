import path from 'node:path';
import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { readToolEntries } from '../readToolEntries.js';

describe('readToolEntries', () => {
  let testDirectory;
  beforeEach(() => {
    testDirectory = tmpDirectory('readToolEntries');
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  it('extracts calls and result sizes, ignoring everything else', async () => {
    const file = path.join(testDirectory, 'session.jsonl');
    const lines = [
      'not json "tool_use"',
      JSON.stringify({ message: { content: 'a "tool_use" in a string' } }),
      JSON.stringify({
        message: {
          content: [
            { type: 'text', text: 'hello' },
            { type: 'tool_use', id: 'a', name: 'Read', input: {} },
          ],
        },
      }),
      JSON.stringify({
        message: {
          content: [
            {
              type: 'tool_result',
              tool_use_id: 'a',
              content: _.repeat('x', 260),
            },
            {
              type: 'tool_result',
              tool_use_id: 'b',
              content: [
                { type: 'image', source: { data: _.repeat('A', 4_000_000) } },
              ],
            },
          ],
        },
      }),
    ];
    await write(lines.join('\n'), file);

    const actual = await readToolEntries(file);
    expect(actual).toEqual([
      { toolUseId: 'a', name: 'Read' },
      { toolUseId: 'a', tokens: 100 },
      { toolUseId: 'b', tokens: 1000 },
    ]);
  });
});
