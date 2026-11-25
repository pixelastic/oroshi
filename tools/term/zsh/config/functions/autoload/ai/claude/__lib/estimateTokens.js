import { _ } from 'golgoth';

export let __;

// Calibrated on 903 text tool results from 40 sessions: a linear fit of the
// real cache write delta (cache_creation + input tokens of the next turn,
// minus the previous turn output) against the characters gives 2.6. The fit
// also shows a fixed ~480 tokens per turn, which is not part of the result.
const CHARACTERS_PER_TOKEN = 2.6;
// Images and documents hold base64 data: its length says nothing about tokens.
// Calibrated on 99 single-image tool results from 34 sessions: median 1024
// tokens, same overhead removed. Documents have no samples and share the value.
const BINARY_BLOCK_TOKENS = 1000;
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
   * Estimate a text from its character count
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
