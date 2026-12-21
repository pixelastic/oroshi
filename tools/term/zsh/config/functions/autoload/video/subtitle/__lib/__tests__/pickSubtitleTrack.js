import { pickSubtitleTrack } from '../pickSubtitleTrack.js';

describe('pickSubtitleTrack', () => {
  it.each([
    {
      title: 'the first track without a language',
      tracks: [
        { index: 0, language: 'spa', codec: 'subrip' },
        { index: 1, language: 'eng', codec: 'subrip' },
      ],
      language: undefined,
      expected: { index: 0, language: 'spa', codec: 'subrip' },
    },
    {
      title: 'the first text track, ignoring image-based tracks',
      tracks: [
        { index: 0, language: 'eng', codec: 'hdmv_pgs_subtitle' },
        { index: 1, language: 'eng', codec: 'dvd_subtitle' },
        { index: 2, language: 'fre', codec: 'subrip' },
      ],
      language: undefined,
      expected: { index: 2, language: 'fre', codec: 'subrip' },
    },
    {
      title: 'null when every track is image-based',
      tracks: [{ index: 0, language: 'eng', codec: 'hdmv_pgs_subtitle' }],
      language: undefined,
      expected: null,
    },
    {
      title: 'null for an empty list',
      tracks: [],
      language: undefined,
      expected: null,
    },
    {
      title: 'the first match for a language',
      tracks: [
        { index: 0, language: 'eng', codec: 'subrip' },
        { index: 1, language: 'fre', codec: 'subrip' },
        { index: 2, language: 'fre', codec: 'ass' },
      ],
      language: 'fr',
      expected: { index: 1, language: 'fre', codec: 'subrip' },
    },
    {
      title: 'a language matching a track tagged with an alias',
      tracks: [
        { index: 0, language: 'eng', codec: 'subrip' },
        { index: 1, language: 'fra', codec: 'subrip' },
      ],
      language: 'fr',
      expected: { index: 1, language: 'fra', codec: 'subrip' },
    },
    {
      title: 'null when the language has no track',
      tracks: [{ index: 0, language: 'eng', codec: 'subrip' }],
      language: 'fr',
      expected: null,
    },
    {
      title: 'null when the language only has an image-based track',
      tracks: [{ index: 0, language: 'fre', codec: 'dvd_subtitle' }],
      language: 'fr',
      expected: null,
    },
    {
      title: 'null when the only tracks have an unknown language',
      tracks: [{ index: 0, language: 'und', codec: 'subrip' }],
      language: 'en',
      expected: null,
    },
  ])('picks $title', ({ tracks, language, expected }) => {
    const actual = pickSubtitleTrack(tracks, language);

    expect(actual).toEqual(expected);
  });
});
