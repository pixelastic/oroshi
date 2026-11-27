import { buildSlideFields } from '../buildSlideFields.js';

describe('buildSlideFields', () => {
  it('asks for the frame, the kinds of Elements and the speaker notes', () => {
    const actual = buildSlideFields();

    expect(actual).toContain('isSkipped');
    expect(actual).toContain('speakerNotesObjectId');
    expect(actual).toContain('pageElements(objectId,size,transform,');
    expect(actual).toContain('image.contentUrl');
  });

  it('does not ask for the layout nor the text styles', () => {
    const actual = buildSlideFields();

    expect(actual).not.toMatch(/layout|style/i);
  });
});
