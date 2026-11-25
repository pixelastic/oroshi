import { utimes } from 'node:fs/promises';
import path from 'node:path';
import { _ } from 'golgoth';
import { remove, tmpDirectory, write } from 'firost';
import { __, listSessions } from '../listSessions.js';

describe('listSessions', () => {
  let testDirectory;
  beforeEach(() => {
    testDirectory = tmpDirectory('listSessions');
  });
  afterEach(async () => {
    await remove(testDirectory);
  });

  /**
   * Write a session file
   * @param {string} sessionId - Session uuid
   * @param {object[]} entries - Entries of the file, one per line
   * @returns {Promise<string>} Absolute path of the file
   */
  async function writeSession(sessionId, entries) {
    const file = path.join(testDirectory, `${sessionId}.jsonl`);
    await write(entries.map((entry) => JSON.stringify(entry)).join('\n'), file);
    return file;
  }

  it('titles a session with its ai-title', async () => {
    const file = await writeSession('abc-123', [
      { type: 'user', message: { content: 'first prompt' } },
      { type: 'ai-title', aiTitle: 'Fix the login bug' },
    ]);
    vi.spyOn(__, 'resolveFiles').mockReturnValue([file]);

    const actual = await listSessions('/some/worktree');
    expect(actual).toHaveLength(1);
    expect(actual[0]).toMatchObject({
      uuid: 'abc-123',
      title: 'Fix the login bug',
    });
  });

  it.each([
    {
      title: 'string content',
      content: 'first prompt',
    },
    {
      title: 'text blocks',
      content: [{ type: 'text', text: 'first prompt' }],
    },
  ])('falls back to the first prompt with $title', async ({ content }) => {
    const file = await writeSession('abc-123', [
      { type: 'user', message: { content } },
      { type: 'user', message: { content: 'second prompt' } },
    ]);
    vi.spyOn(__, 'resolveFiles').mockReturnValue([file]);

    const actual = await listSessions('/some/worktree');
    expect(actual).toHaveProperty('0.title', 'first prompt');
  });

  it('skips sub-agent files and sorts the newest session first', async () => {
    const older = await writeSession('older', [
      { type: 'ai-title', aiTitle: 'Older' },
    ]);
    const newer = await writeSession('newer', [
      { type: 'ai-title', aiTitle: 'Newer' },
    ]);
    const subagent = path.join(
      testDirectory,
      'newer',
      'subagents',
      'agent-1.jsonl',
    );
    await write('{}', subagent);
    await utimes(older, new Date('2026-01-01'), new Date('2026-01-01'));
    await utimes(newer, new Date('2026-02-01'), new Date('2026-02-01'));
    vi.spyOn(__, 'resolveFiles').mockReturnValue([older, subagent, newer]);

    const actual = await listSessions('/some/worktree');
    expect(_.map(actual, 'uuid')).toEqual(['newer', 'older']);
  });
});
