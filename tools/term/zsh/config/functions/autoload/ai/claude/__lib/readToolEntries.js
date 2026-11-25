import { createReadStream } from 'node:fs';
import readline from 'node:readline';
import { _ } from 'golgoth';
import { estimateTokens } from './estimateTokens.js';

export let __;

/**
 * Stream a session file and list its tool calls and tool result sizes.
 * Results are reduced to their estimated tokens, so huge results are not kept.
 * @param {string} file - Absolute path to a JSONL session file
 * @returns {object[]} Calls ({ toolUseId, name }) and results
 * ({ toolUseId, tokens })
 */
export async function readToolEntries(file) {
  const stream = readline.createInterface({
    input: createReadStream(file),
    crlfDelay: Infinity,
  });

  const entries = [];
  for await (const raw of stream) {
    entries.push(...__.parseEntries(raw));
  }
  return entries;
}

__ = {
  /**
   * Extract the tool calls and results of a JSONL line
   * @param {string} raw - A JSONL line
   * @returns {object[]} The entries of the line, empty for most lines
   */
  parseEntries(raw) {
    // Most lines carry no tool block: skip their costly parsing
    if (!_.includes(raw, '"tool_use"') && !_.includes(raw, '"tool_result"')) {
      return [];
    }

    const blocks = __.parseBlocks(raw);
    return _.chain(blocks)
      .map((block) => {
        if (block.type === 'tool_use') {
          return { toolUseId: block.id, name: block.name };
        }
        if (block.type === 'tool_result') {
          return {
            toolUseId: block.tool_use_id,
            tokens: estimateTokens(block.content ?? ''),
          };
        }
        return null;
      })
      .compact()
      .value();
  },

  /**
   * Parse a JSON line, ignoring the broken ones
   * @param {string} raw - A JSONL line
   * @returns {object[]} Content blocks of the message, if any
   */
  parseBlocks(raw) {
    try {
      const content = JSON.parse(raw)?.message?.content;
      return _.isArray(content) ? content : [];
    } catch {
      return [];
    }
  },
};
