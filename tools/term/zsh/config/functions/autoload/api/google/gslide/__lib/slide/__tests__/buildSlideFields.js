import { buildSlideFields } from '../buildSlideFields.js';

describe('buildSlideFields', () => {
  it('asks for the frame, the kinds of Elements and the speaker notes', () => {
    const actual = buildSlideFields();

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
    expect(actual).toEqual(
      `objectId,slideProperties(isSkipped,${notes}),pageElements(${elements})`,
    );
  });

  it('does not ask for the layout nor the text styles', () => {
    const actual = buildSlideFields();

    expect(actual).not.toMatch(/layout|style/i);
  });
});
