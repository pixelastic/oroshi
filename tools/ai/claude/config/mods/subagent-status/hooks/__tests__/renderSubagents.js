import { renderSubagents } from '../renderSubagents.js';

describe('renderSubagents', () => {
  const nbsp = '\u00a0';
  const marker = '\u2042';
  const theme = {
    icon: '\u{f0000}\u2002',
    colors: { pending: 205, reviewCode: 115, reviewSpec: 44, running: 146 },
  };
  const running = { status: 'running', description: 'Fetch docs' };
  const line = `LEFT${nbsp}${marker}${nbsp}BG${nbsp.repeat(20)}MCP${nbsp}model`;
  /**
   * Build the icon the renderer draws in one color
   * @param {number} color - ANSI color
   * @returns {string} Colored icon
   */
  const icon = (color) => `\x1b[38;5;${color}m${theme.icon}\x1b[39m`;

  /**
   * Count the columns of a line, a nerd font glyph taking two
   * @param {string} text - Line with ANSI colors
   * @returns {number} Columns
   */
  const width = (text) => {
    // eslint-disable-next-line no-control-regex
    const visible = text.replace(/\x1b\[[0-9;]*m/g, '');
    const glyphs = visible.match(/\p{Co}/gu) || [];
    return [...visible].length + glyphs.length;
  };

  it('draws one icon per active agent, in list order', () => {
    const agents = [
      { status: 'pending', description: 'Wait' },
      running,
      { status: 'waiting', description: 'Ask' },
    ];

    const actual = renderSubagents(line, agents, theme);

    const expected = `LEFT${nbsp}${icon(205)}${icon(146)}${icon(146)}${nbsp}BG${nbsp.repeat(12)}MCP${nbsp}model`;
    expect(actual).toEqual(expected);
  });

  it.each(['completed', 'failed', 'killed', 'idle'])(
    'ignores a %s agent',
    (status) => {
      const agents = [{ status, description: 'Done' }, running];

      const actual = renderSubagents(line, agents, theme);

      const expected = `LEFT${nbsp}${icon(146)}${nbsp}BG${nbsp.repeat(18)}MCP${nbsp}model`;
      expect(actual).toEqual(expected);
    },
  );

  it.each([
    { status: 'pending', description: 'Code review', color: 205 },
    { status: 'running', description: 'code Review axis', color: 115 },
    { status: 'running', description: 'SPEC REVIEW', color: 44 },
    { status: 'running', description: 'Review the code', color: 146 },
    { status: 'waiting', description: 'Spec review', color: 44 },
  ])('colors a $status "$description"', ({ color, ...agent }) => {
    const actual = renderSubagents(line, [agent], theme);

    expect(actual).toContain(icon(color));
  });

  it.each([0, 1, 4])('keeps the visible width with %i agents', (count) => {
    const agents = Array(count).fill(running);

    const actual = renderSubagents(line, agents, theme);

    expect(width(actual)).toEqual(width(line));
  });

  it.each([
    {
      title: 'between two segments',
      input: `A${nbsp}${marker}${nbsp}B${nbsp.repeat(4)}C`,
      expected: `A${nbsp}B${nbsp.repeat(6)}C`,
    },
    {
      title: 'last on the left',
      input: `A${nbsp}${marker}${nbsp.repeat(4)}C`,
      expected: `A${nbsp.repeat(6)}C`,
    },
    {
      title: 'first of the line',
      input: `${marker}${nbsp}B${nbsp.repeat(4)}C`,
      expected: `B${nbsp.repeat(6)}C`,
    },
  ])('leaves no marker without agent: $title', ({ input, expected }) => {
    const actual = renderSubagents(input, [], theme);

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'with agents',
      agents: [running],
      expected: `A${nbsp}${icon(146)}`,
    },
    { title: 'without agent', agents: [], expected: 'A' },
  ])('works without a right part, $title', ({ agents, expected }) => {
    const actual = renderSubagents(`A${nbsp}${marker}`, agents, theme);

    expect(actual).toEqual(expected);
  });

  it('keeps at least one space when the padding is too short', () => {
    const input = `A${nbsp}${marker}${nbsp.repeat(2)}C`;

    const actual = renderSubagents(input, [running, running], theme);

    expect(actual).toEqual(`A${nbsp}${icon(146)}${icon(146)}${nbsp}C`);
  });

  it('never outputs a full reset after an icon', () => {
    const actual = renderSubagents(line, [running, running], theme);

    expect(actual).not.toContain('\x1b[0m');
  });

  it('leaves a text without marker unchanged', () => {
    const input = `A${nbsp.repeat(4)}C`;

    const actual = renderSubagents(input, [running], theme);

    expect(actual).toEqual(input);
  });
});
