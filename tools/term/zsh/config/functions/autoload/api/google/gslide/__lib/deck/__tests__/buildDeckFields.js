import { buildDeckFields } from '../buildDeckFields.js';

describe('buildDeckFields', () => {
  it('asks for the slides with their frames and plain text, without text styles', () => {
    const actual = buildDeckFields();

    expect(actual).toEqual(
      'presentationId,title,pageSize,slides(objectId,slideProperties.isSkipped,pageElements(size,transform,shape.text.textElements.textRun.content))',
    );
  });
});
