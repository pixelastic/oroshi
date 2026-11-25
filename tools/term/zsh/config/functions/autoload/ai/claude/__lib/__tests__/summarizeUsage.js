import path from 'node:path';
import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { summarizeUsage } from '../summarizeUsage.js';

describe('summarizeUsage', () => {
  let projectsDirectory;
  let projectDirectory;

  /**
   * Build one JSONL line of an assistant message
   * @param {string} id - Message id
   * @param {string} requestId - Request id
   * @param {number[]} tokens - input, output, cacheRead, cacheWrite
   * @returns {string} A JSONL line
   */
  function message(id, requestId, tokens) {
    const [input, output, cacheRead, cacheWrite] = tokens;
    return JSON.stringify({
      requestId,
      message: {
        id,
        usage: {
          input_tokens: input,
          output_tokens: output,
          cache_read_input_tokens: cacheRead,
          cache_creation_input_tokens: cacheWrite,
        },
      },
    });
  }

  /**
   * Write a session file, and optionally one sub-agent file
   * @param {string} sessionId - Session uuid
   * @param {string[]} lines - Lines of the main session file
   * @param {string[]} [subagentLines] - Lines of one sub-agent file
   */
  async function writeSession(sessionId, lines, subagentLines) {
    await write(
      lines.join('\n'),
      path.join(projectDirectory, `${sessionId}.jsonl`),
    );
    if (!subagentLines) {
      return;
    }
    await write(
      subagentLines.join('\n'),
      path.join(projectDirectory, sessionId, 'subagents', 'agent-1.jsonl'),
    );
  }

  beforeEach(async () => {
    projectsDirectory = tmpDirectory('summarizeUsage');
    projectDirectory = path.join(projectsDirectory, '-home-tim-project');

    // Same message streamed on three lines
    await writeSession('dup', [
      message('m1', 'r1', [10, 5, 20, 30]),
      message('m1', 'r1', [10, 5, 20, 30]),
      message('m1', 'r1', [10, 5, 20, 30]),
    ]);
    // Streamed message whose output grows: the highest output wins
    await writeSession('growing', [
      message('m1', 'r1', [1, 1, 0, 0]),
      message('m1', 'r1', [2, 9, 7, 8]),
      message('m1', 'r1', [3, 4, 0, 0]),
    ]);
    // Sub-agent usage counts in its parent session
    await writeSession(
      'sub',
      [message('m1', 'r1', [1, 2, 3, 4])],
      [message('m2', 'r2', [10, 20, 30, 40])],
    );
    // Same message in main file and sub-agent file counts once
    await writeSession(
      'resumed',
      [message('m1', 'r1', [1, 3, 0, 0])],
      [message('m1', 'r1', [2, 8, 0, 0])],
    );
    // Broken lines are ignored
    await writeSession('invalid', [
      'not json',
      '',
      '{"type":"user"}',
      '{"truncated":',
      message('m1', 'r1', [1, 1, 1, 1]),
    ]);
    // Each token type is summed on its own
    await writeSession('types', [
      message('m1', 'r1', [1, 2, 4, 8]),
      message('m2', 'r2', [16, 32, 64, 128]),
    ]);
  });
  afterEach(async () => {
    await remove(projectsDirectory);
  });

  it.each([
    {
      input: 'dup',
      expected: { input: 10, output: 5, cacheRead: 20, cacheWrite: 30 },
    },
    {
      input: 'growing',
      expected: { input: 2, output: 9, cacheRead: 7, cacheWrite: 8 },
    },
    {
      input: 'sub',
      expected: { input: 11, output: 22, cacheRead: 33, cacheWrite: 44 },
    },
    {
      input: 'resumed',
      expected: { input: 2, output: 8, cacheRead: 0, cacheWrite: 0 },
    },
    {
      input: 'invalid',
      expected: { input: 1, output: 1, cacheRead: 1, cacheWrite: 1 },
    },
    {
      input: 'types',
      expected: { input: 17, output: 34, cacheRead: 68, cacheWrite: 136 },
    },
  ])('totals of $input', async ({ input, expected }) => {
    const actual = await summarizeUsage('session', input, {
      projectsDirectory,
    });
    expect(actual).toEqual(expected);
  });

  it('reads a very large line without crashing', async () => {
    const padding = _.repeat('x', 20 * 1024 * 1024);
    const bigLine = JSON.stringify({ padding, message: { id: 'big' } });
    await writeSession('large', [bigLine, message('m1', 'r1', [5, 5, 5, 5])]);

    const actual = await summarizeUsage('session', 'large', {
      projectsDirectory,
    });
    expect(actual).toEqual({
      input: 5,
      output: 5,
      cacheRead: 5,
      cacheWrite: 5,
    });
  });

  it('throws on an unknown session', async () => {
    let actual = null;
    try {
      await summarizeUsage('session', 'nope', { projectsDirectory });
    } catch (error) {
      actual = error;
    }
    expect(actual).toHaveProperty('message', 'Unknown session: nope');
  });

  describe('tools', () => {
    /**
     * Build one JSONL line holding tool blocks
     * @param {object[]} blocks - Content blocks
     * @returns {string} A JSONL line
     */
    function toolLine(blocks) {
      return JSON.stringify({ message: { content: blocks } });
    }
    const call = (id, name) => ({ type: 'tool_use', id, name, input: {} });
    const result = (id, content) => ({
      type: 'tool_result',
      tool_use_id: id,
      content,
    });

    beforeEach(async () => {
      await writeSession(
        'tools',
        [
          message('m1', 'r1', [1, 1, 1, 1]),
          toolLine([call('a', 'Read'), call('b', 'Bash')]),
          toolLine([
            result('a', _.repeat('x', 260)),
            result('b', _.repeat('x', 26)),
            result('orphan', _.repeat('x', 5)),
          ]),
        ],
        [
          // Resumed history: the same call and result again
          toolLine([call('a', 'Read')]),
          toolLine([result('a', _.repeat('x', 260))]),
          toolLine([
            call('c', 'Read'),
            result('c', [
              { type: 'image', source: { data: _.repeat('A', 4_000_000) } },
            ]),
          ]),
        ],
      );
    });

    it('adds one row per tool, deduplicated and sorted', async () => {
      const actual = await summarizeUsage('session', 'tools', {
        projectsDirectory,
        tools: true,
      });
      expect(actual).toHaveProperty('tools', [
        { name: 'Read', calls: 2, estimatedTokens: 1100 },
        { name: 'Bash', calls: 1, estimatedTokens: 10 },
        { name: 'unknown', calls: 1, estimatedTokens: 2 },
      ]);
    });

    it('keeps the token totals when tools are requested', async () => {
      const actual = await summarizeUsage('session', 'tools', {
        projectsDirectory,
        tools: true,
      });
      expect(actual).toMatchObject({
        input: 1,
        output: 1,
        cacheRead: 1,
        cacheWrite: 1,
      });
    });

    it('has no tools field without the option', async () => {
      const actual = await summarizeUsage('session', 'tools', {
        projectsDirectory,
      });
      expect(actual).not.toHaveProperty('tools');
    });
  });
});
