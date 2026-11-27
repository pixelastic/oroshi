import { formatSlide } from '../formatSlide.js';

describe('formatSlide', () => {
  const frame = {
    size: {
      width: { magnitude: 7620000, unit: 'EMU' },
      height: { magnitude: 762000, unit: 'EMU' },
    },
    transform: {
      scaleX: 1,
      scaleY: 1,
      translateX: 508000,
      translateY: 381000,
      unit: 'EMU',
    },
  };
  const text = (content) => ({
    text: { textElements: [{ textRun: { content } }] },
  });
  const slide = (pageElements = [], notes = '') => ({
    objectId: 'g1',
    slideProperties: {
      isSkipped: true,
      notesPage: {
        notesProperties: { speakerNotesObjectId: 'notes' },
        pageElements: [{ objectId: 'notes', shape: text(notes) }],
      },
    },
    pageElements,
  });

  it('returns the identity of the Slide', () => {
    const actual = formatSlide(slide(), { slideIndex: 3 });

    expect(actual).toEqual({
      slideId: 'g1',
      slideIndex: 3,
      isSkipped: true,
      notes: '',
      elements: [],
    });
  });

  it('is not skipped when the API says nothing', () => {
    const input = slide();
    delete input.slideProperties.isSkipped;

    const actual = formatSlide(input, { slideIndex: 1 });

    expect(actual).toHaveProperty('isSkipped', false);
  });

  it('converts EMU to points, with the scale applied to the size', () => {
    const input = slide([
      {
        objectId: 'a',
        ...frame,
        transform: { ...frame.transform, scaleX: 0.5, scaleY: 2 },
        shape: { shapeType: 'TEXT_BOX', ...text('Title') },
      },
    ]);

    const [actual] = formatSlide(input, { slideIndex: 1 }).elements;

    expect(actual).toMatchObject({
      elementId: 'a',
      position: { x: 40, y: 30 },
      size: { width: 300, height: 120 },
    });
  });

  it('reads a position in points', () => {
    const input = slide([
      {
        objectId: 'a',
        ...frame,
        transform: { translateX: 40, unit: 'PT' },
        shape: text('Title'),
      },
    ]);

    const [actual] = formatSlide(input, { slideIndex: 1 }).elements;

    expect(actual).toHaveProperty('position', { x: 40, y: 0 });
  });

  it.each([
    {
      title: 'a shape with text is a text',
      pageElement: { shape: { shapeType: 'TEXT_BOX', ...text('Hi\n') } },
      expected: { type: 'text', text: { content: 'Hi' } },
    },
    {
      title: 'a shape without text is a shape',
      pageElement: { shape: { shapeType: 'ELLIPSE' } },
      expected: { type: 'shape', shape: { shapeType: 'ELLIPSE' } },
    },
    {
      title: 'an image carries its url',
      pageElement: { image: { contentUrl: 'https://img/a.png' } },
      expected: { type: 'image', image: { url: 'https://img/a.png' } },
    },
    {
      title: 'a line carries its type',
      pageElement: { line: { lineType: 'STRAIGHT_LINE' } },
      expected: { type: 'line', line: { lineType: 'STRAIGHT_LINE' } },
    },
    {
      title: 'a video carries its url',
      pageElement: { video: { url: 'https://video/a' } },
      expected: { type: 'video', video: { url: 'https://video/a' } },
    },
    {
      title: 'a table carries its size and the text of its cells',
      pageElement: {
        table: {
          rows: 2,
          columns: 2,
          tableRows: [
            { tableCells: [text('A\n'), {}] },
            { tableCells: [text('C\n'), text('D\n')] },
          ],
        },
      },
      expected: {
        type: 'table',
        table: {
          rows: 2,
          columns: 2,
          cells: [
            ['A', ''],
            ['C', 'D'],
          ],
        },
      },
    },
    {
      title: 'an unknown kind falls back to unknown',
      pageElement: { wordArt: {} },
      expected: { type: 'unknown', unknown: {} },
    },
  ])(
    'names the sub-key after the type: $title',
    ({ pageElement, expected }) => {
      const input = slide([{ objectId: 'a', ...frame, ...pageElement }]);

      const [actual] = formatSlide(input, { slideIndex: 1 }).elements;

      expect(actual).toMatchObject(expected);
    },
  );

  it('formats the children of a group, in the same syntax', () => {
    const input = slide([
      {
        objectId: 'grp',
        ...frame,
        elementGroup: {
          children: [
            { objectId: 'c1', ...frame, shape: text('One') },
            { objectId: 'c2', ...frame, image: { contentUrl: 'https://i' } },
          ],
        },
      },
    ]);

    const [actual] = formatSlide(input, { slideIndex: 1 }).elements;

    expect(actual).toHaveProperty('type', 'group');
    expect(actual.group.elements).toMatchObject([
      { elementId: 'c1', type: 'text', text: { content: 'One' } },
      { elementId: 'c2', type: 'image', image: { url: 'https://i' } },
    ]);
  });

  it('keeps the stacking order of the API', () => {
    const input = slide([
      { objectId: 'back', ...frame, image: { contentUrl: 'u' } },
      { objectId: 'middle', ...frame, shape: text('m') },
      { objectId: 'front', ...frame, line: {} },
    ]);

    const actual = formatSlide(input, { slideIndex: 1 }).elements;

    expect(actual.map((element) => element.elementId)).toEqual([
      'back',
      'middle',
      'front',
    ]);
  });

  it('does not expose the layout nor the text styles', () => {
    const input = slide([
      {
        objectId: 'a',
        ...frame,
        shape: {
          ...text('Hi'),
          text: {
            textElements: [
              { textRun: { content: 'Hi', style: { bold: true } } },
            ],
          },
        },
      },
    ]);
    input.slideProperties.layoutObjectId = 'layout';

    const actual = formatSlide(input, { slideIndex: 1 });

    expect(JSON.stringify(actual)).not.toMatch(/layout|bold/);
  });

  it('reads the speaker notes from the notes page', () => {
    const actual = formatSlide(slide([], 'Say hello\n'), { slideIndex: 1 });

    expect(actual).toHaveProperty('notes', 'Say hello');
  });

  it.each([
    { title: 'no notes shape', notesPage: { pageElements: [] } },
    { title: 'no notes page', notesPage: undefined },
    {
      title: 'a notes shape without text',
      notesPage: {
        notesProperties: { speakerNotesObjectId: 'notes' },
        pageElements: [{ objectId: 'notes', shape: {} }],
      },
    },
  ])('gives empty notes with $title', ({ notesPage }) => {
    const input = slide();
    input.slideProperties.notesPage = notesPage;

    const actual = formatSlide(input, { slideIndex: 1 });

    expect(actual).toHaveProperty('notes', '');
  });

  it('gives no elements for a Slide without pageElements', () => {
    const input = slide();
    delete input.pageElements;

    const actual = formatSlide(input, { slideIndex: 1 });

    expect(actual).toHaveProperty('elements', []);
  });
});
