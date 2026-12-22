/**
 * Tell whether the result of a tool is a new file with something to draw
 * @param {object} [output] - Result of the tool call, or its error text
 * @returns {boolean} True for a Write that created a file with content
 */
export function isCreatedFile(output) {
  return output?.type === 'create' && Boolean(output.content);
}
