/**
 * Build the fields mask of presentations.pages.get for one Slide: its frame
 * and kind of Elements, the plain text, and the speaker notes. It drops the
 * text styles and the layout. A group keeps its children unmasked, since a
 * mask cannot recurse
 * @returns {string} The fields mask
 */
export function buildSlideFields() {
  const text = 'text.textElements.textRun.content';
  const elements = [
    'objectId',
    'size',
    'transform',
    `shape(shapeType,${text})`,
    'image.contentUrl',
    'video.url',
    'line.lineType',
    `table(rows,columns,tableRows.tableCells.${text})`,
    'elementGroup',
  ].join(',');
  const notes = `notesPage(notesProperties.speakerNotesObjectId,pageElements(objectId,shape.${text}))`;
  return `objectId,slideProperties(isSkipped,${notes}),pageElements(${elements})`;
}
