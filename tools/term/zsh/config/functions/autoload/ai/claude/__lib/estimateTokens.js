import { _ } from 'golgoth';

export let __;

const CHARACTERS_PER_TOKEN = 4;
// Images and documents hold base64 data: its length says nothing about tokens
const BINARY_BLOCK_TOKENS = 1500;
const BINARY_BLOCK_TYPES = ['image', 'document'];

/**
 * Estimate the tokens a tool result puts in the context
 * @param {string|object[]} content - Content of a tool_result: a text, or a
 * list of content blocks
 * @returns {number} Estimated tokens
 */
export function estimateTokens(content) {
  if (_.isString(content)) {
    return __.estimateText(content);
  }
  return _.sumBy(content, (block) => __.estimateBlock(block));
}

__ = {
  /**
   * Estimate a text at 4 characters per token
   * @param {string} text - Any text
   * @returns {number} Estimated tokens
   */
  estimateText(text) {
    return Math.ceil(text.length / CHARACTERS_PER_TOKEN);
  },

  /**
   * Estimate one content block
   * @param {object} block - A content block
   * @returns {number} Estimated tokens
   */
  estimateBlock(block) {
    if (_.includes(BINARY_BLOCK_TYPES, block.type)) {
      return BINARY_BLOCK_TOKENS;
    }
    return __.estimateText(block.text ?? JSON.stringify(block));
  },
};
