import { buildDownloadPath } from '../buildDownloadPath.js';

describe('buildDownloadPath', () => {
  beforeEach(() => {
    vi.spyOn(process, 'cwd').mockReturnValue('/work');
  });

  it.each([
    {
      title:
        'names a Deck after the slug of its title, in the current directory',
      options: { deckTitle: 'Café & Roadmap', extension: 'pdf' },
      expected: '/work/cafe-roadmap.pdf',
    },
    {
      title: 'adds -slide-N for a Slide',
      options: { deckTitle: 'Roadmap', slideIndex: 3, extension: 'png' },
      expected: '/work/roadmap-slide-3.png',
    },
    {
      title: 'uses --output as it is when it is absolute',
      options: {
        deckTitle: 'Roadmap',
        extension: 'pdf',
        output: '/tmp/out/deck.pdf',
      },
      expected: '/tmp/out/deck.pdf',
    },
    {
      title: 'resolves a relative --output against the current directory',
      options: {
        deckTitle: 'Roadmap',
        extension: 'pdf',
        output: 'out/deck.pdf',
      },
      expected: '/work/out/deck.pdf',
    },
  ])('$title', ({ options, expected }) => {
    expect(buildDownloadPath(options)).toEqual(expected);
  });
});
