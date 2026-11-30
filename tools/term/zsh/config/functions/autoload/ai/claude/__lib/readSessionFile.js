import { _ } from 'golgoth';
import { parseLine, readLines } from './sessionFiles.js';

export let __;

/**
 * Stream a session file and list its messages with token usage.
 * Streaming avoids loading files larger than the max string length.
 * A message streamed on several lines is kept once, with its highest output.
 * @param {string} file - Absolute path to a JSONL session file
 * @returns {object[]} One entry per message: key, usage, and when it was sent
 * (at), by which model, from which directory (cwd) and Git branch
 */
export async function readSessionFile(file) {
  const messages = [];
  for await (const raw of readLines(file)) {
    const message = __.parseMessage(raw);
    if (message) {
      messages.push(message);
    }
  }

  return _.chain(messages)
    .groupBy('key')
    .map((group) => _.maxBy(group, 'usage.output'))
    .value();
}

__ = {
  /**
   * Extract the message key and usage of a JSONL line
   * @param {string} raw - A JSONL line
   * @returns {object|null} The message, or null if the line has no usage
   */
  parseMessage(raw) {
    // Most lines carry no usage: skip their costly parsing
    if (!_.includes(raw, '"usage"')) {
      return null;
    }

    const line = parseLine(raw);
    const message = line?.message || {};
    const { id, usage } = message;
    if (!id || !usage) {
      return null;
    }

    return {
      key: `${id}:${line.requestId}`,
      at: line.timestamp,
      model: message.model,
      cwd: line.cwd,
      branch: line.gitBranch,
      usage: {
        input: usage.input_tokens || 0,
        output: usage.output_tokens || 0,
        cacheRead: usage.cache_read_input_tokens || 0,
        cacheWrite: usage.cache_creation_input_tokens || 0,
      },
    };
  },
};
