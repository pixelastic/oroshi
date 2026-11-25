import { createReadStream } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import readline from 'node:readline';
import { _, pMap } from 'golgoth';
import { glob } from 'firost';

export let __;

/**
 * Summarize token usage across all Claude Code session files
 * @param {object} [options] - Options
 * @param {string} [options.sessionId] - Restrict the summary to one session
 * @returns {object} Totals, per-project totals and per-tool stats
 */
export async function summarizeUsage(options = {}) {
  const files = await __.listFiles(options.sessionId);
  const parsed = await pMap(files, (file) => __.parseFile(file), {
    concurrency: 10,
  });

  const messages = _.chain(parsed)
    .flatMap('messages')
    .groupBy('key')
    .map((group) => _.maxBy(group, 'usage.output'))
    .value();

  return {
    fileCount: files.length,
    messageCount: messages.length,
    totals: __.sumUsage(messages),
    projects: __.groupByProject(messages),
    tools: __.mergeTools(_.flatMap(parsed, 'tools')),
  };
}

__ = {
  /**
   * List the session files, including sub-agent files
   * @param {string} [sessionId] - Restrict to one session
   * @returns {string[]} Absolute file paths
   */
  async listFiles(sessionId) {
    const root = path.join(os.homedir(), '.claude', 'projects');
    const name = sessionId || '*';
    return await glob([
      `${root}/*/${name}.jsonl`,
      `${root}/*/${name}/subagents/*.jsonl`,
    ]);
  },

  /**
   * Parse one JSONL file into deduplicable messages and tool stats
   * @param {string} file - Absolute file path
   * @returns {object} Messages with usage, and tool stats
   */
  async parseFile(file) {
    const root = path.join(os.homedir(), '.claude', 'projects');
    const project = path.relative(root, file).split(path.sep)[0];
    const lines = await __.readSlimLines(file);

    const messages = _.chain(lines)
      .filter((line) => line.message?.usage && line.message?.id)
      .map((line) => {
        const usage = line.message.usage;
        return {
          key: `${line.message.id}:${line.requestId}`,
          project,
          usage: {
            input: usage.input_tokens || 0,
            output: usage.output_tokens || 0,
            cacheRead: usage.cache_read_input_tokens || 0,
            cacheWrite: usage.cache_creation_input_tokens || 0,
          },
        };
      })
      .value();

    return { messages, tools: __.extractTools(lines) };
  },

  /**
   * Pair each tool call with the size of its result
   * @param {object[]} lines - Parsed JSONL lines
   * @returns {object[]} One entry per tool call: name and result characters
   */
  extractTools(lines) {
    const blocks = _.chain(lines)
      .map('message.content')
      .filter(_.isArray)
      .flatten()
      .value();

    const names = _.chain(blocks)
      .filter({ type: 'tool_use' })
      .keyBy('id')
      .mapValues('name')
      .value();

    return _.chain(blocks)
      .filter({ type: 'tool_result' })
      .map((block) => ({
        name: names[block.tool_use_id] || 'unknown',
        chars: block.chars,
      }))
      .value();
  },

  /**
   * Stream a JSONL file, keeping only the fields needed for usage stats.
   * Streaming avoids loading files larger than the max string length.
   * @param {string} file - Absolute file path
   * @returns {object[]} Slim lines: requestId and message id, usage, blocks
   */
  async readSlimLines(file) {
    const slim = [];
    const stream = readline.createInterface({
      input: createReadStream(file),
      crlfDelay: Infinity,
    });
    for await (const raw of stream) {
      const line = __.safeParse(raw);
      if (!line?.message) {
        continue;
      }
      const { id, usage, content } = line.message;
      slim.push({
        requestId: line.requestId,
        message: { id, usage, content: __.slimBlocks(content) },
      });
    }
    return slim;
  },

  /**
   * Reduce content blocks to what tool stats need
   * @param {*} content - Message content, string or array of blocks
   * @returns {object[]} Slim tool_use and tool_result blocks
   */
  slimBlocks(content) {
    return _.chain(content)
      .castArray()
      .filter((block) => _.includes(['tool_use', 'tool_result'], block?.type))
      .map((block) => ({
        type: block.type,
        id: block.id,
        name: block.name,
        tool_use_id: block.tool_use_id,
        chars: JSON.stringify(block.content || '').length,
      }))
      .value();
  },

  /**
   * Parse a JSON line, ignoring the broken ones
   * @param {string} line - A JSONL line
   * @returns {object|null} The parsed line, or null
   */
  safeParse(line) {
    try {
      return JSON.parse(line);
    } catch {
      return null;
    }
  },

  /**
   * Sum the four token types
   * @param {object[]} messages - Messages with usage
   * @returns {object} Sum of each token type
   */
  sumUsage(messages) {
    return _.reduce(
      messages,
      (sum, { usage }) => ({
        input: sum.input + usage.input,
        output: sum.output + usage.output,
        cacheRead: sum.cacheRead + usage.cacheRead,
        cacheWrite: sum.cacheWrite + usage.cacheWrite,
      }),
      { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
    );
  },

  /**
   * Sum usage per project
   * @param {object[]} messages - Messages with usage
   * @returns {object[]} Projects with totals, biggest first
   */
  groupByProject(messages) {
    return _.chain(messages)
      .groupBy('project')
      .map((group, project) => ({ project, ...__.sumUsage(group) }))
      .orderBy((row) => row.output + row.cacheWrite, 'desc')
      .value();
  },

  /**
   * Merge tool entries per tool name
   * @param {object[]} entries - One entry per tool call
   * @returns {object[]} Tools with call count and result chars, biggest first
   */
  mergeTools(entries) {
    return _.chain(entries)
      .groupBy('name')
      .map((group, name) => ({
        name,
        calls: group.length,
        chars: _.sumBy(group, 'chars'),
      }))
      .orderBy('chars', 'desc')
      .value();
  },
};
