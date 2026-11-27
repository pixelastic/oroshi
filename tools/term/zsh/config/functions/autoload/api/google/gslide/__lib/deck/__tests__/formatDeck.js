import { __, formatDeck } from '../formatDeck.js';

describe('formatDeck', () => {
  // 1 point is 12700 EMU
  const pageSize = {
    width: { magnitude: 9144000, unit: 'EMU' },
    height: { magnitude: 5143500, unit: 'EMU' },
  };
  const titleShape = {
    objectId: 'g1_0',
    size: {
      width: { magnitude: 8128000, unit: 'EMU' },
      height: { magnitude: 762000, unit: 'EMU' },
    },
    transform: {
      scaleX: 1,
      scaleY: 1,
      translateX: 508000,
      translateY: 381000,
      unit: 'EMU',
    },
    shape: {
      text: {
        textElements: [
          { endIndex: 1 },
          { textRun: { content: 'Hello\n' } },
          { textRun: { content: 'World\n' } },
        ],
      },
    },
  };
  const image = {
    objectId: 'g1_1',
    size: titleShape.size,
    transform: titleShape.transform,
    image: { contentUrl: 'https://example.com/a.png' },
  };
  const deck = {
    presentationId: 'deckA',
    title: 'My Deck',
    pageSize,
    slides: [
      { objectId: 'g1', pageElements: [titleShape, image] },
      { objectId: 'g2', slideProperties: { isSkipped: true } },
    ],
  };

  beforeEach(() => {
    vi.spyOn(__, 'findSlideTitle').mockReturnValue('Found');
  });

  it('prints the deck with its id, title, url and slides', () => {
    const actual = formatDeck(deck);

    expect(actual).toEqual({
      deckId: 'deckA',
      title: 'My Deck',
      url: 'https://docs.google.com/presentation/d/deckA/edit',
      slides: [
        { slideId: 'g1', slideIndex: 1, isSkipped: false, title: 'Found' },
        { slideId: 'g2', slideIndex: 2, isSkipped: true, title: 'Found' },
      ],
    });
  });

  it('finds the title from the text elements, in points', () => {
    formatDeck(deck);

    expect(__.findSlideTitle).toHaveBeenNthCalledWith(
      1,
      [
        {
          type: 'text',
          position: { x: 40, y: 30 },
          size: { width: 640, height: 60 },
          text: { content: 'Hello\nWorld' },
        },
      ],
      { width: 720, height: 405 },
    );
  });

  it('gives an empty title to a slide without title', () => {
    __.findSlideTitle.mockReturnValue(undefined);

    const actual = formatDeck(deck);

    expect(actual.slides[0]).toHaveProperty('title', '');
  });
});
