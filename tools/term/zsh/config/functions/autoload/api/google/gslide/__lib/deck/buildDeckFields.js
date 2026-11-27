/**
 * Build the fields mask of presentations.get: the slides with the frame and
 * the plain text of their shapes, and nothing else. It drops the text styles,
 * the layouts, the masters and the notes pages, which weigh most of the response
 * @returns {string} The fields mask
 */
export function buildDeckFields() {
  const elements =
    'pageElements(size,transform,shape.text.textElements.textRun.content)';
  const slides = `slides(objectId,slideProperties.isSkipped,${elements})`;
  return `presentationId,title,pageSize,${slides}`;
}
