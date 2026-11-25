import { createReadStream } from 'node:fs';
import readline from 'node:readline';
import { _ } from 'golgoth';

export let __;

/**
 * Stream a session file and list its messages with token usage.
 * Streaming avoids loading files larger than the max string length.
 * A message streamed on several lines is kept once, with its highest output.
 * @param {string} file - Absolute path to a JSONL session file
 * @returns {object[]} One entry per message: key and usage
 */
export async function readSessionFile(file) {
  const stream = readline.createInterface({
    input: createReadStream(file),
    crlfDelay: Infinity,
  });

  const messages = [];
  for await (const raw of stream) {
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
   * Parse a JSON line, ignoring the broken ones
   * @param {string} raw - A JSONL line
   * @returns {object|null} The parsed line, or null
   */
  safeParse(raw) {
    try {
      return JSON.parse(raw);
    } catch {
      return null;
    }
  },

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

    const line = __.safeParse(raw);
    const { id, usage } = line?.message || {};
    if (!id || !usage) {
      return null;
    }

    return {
      key: `${id}:${line.requestId}`,
      usage: {
        input: usage.input_tokens || 0,
        output: usage.output_tokens || 0,
        cacheRead: usage.cache_read_input_tokens || 0,
        cacheWrite: usage.cache_creation_input_tokens || 0,
      },
    };
  },
};
