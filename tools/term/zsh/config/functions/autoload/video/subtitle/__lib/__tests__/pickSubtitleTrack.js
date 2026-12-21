import { pickSubtitleTrack } from '../pickSubtitleTrack.js';

describe('pickSubtitleTrack', () => {
  it.each([
    {
      title: 'the English track over French and other tracks',
      input: [
        { index: 0, language: 'spa', codec: 'subrip' },
        { index: 1, language: 'fre', codec: 'subrip' },
        { index: 2, language: 'eng', codec: 'ass' },
      ],
      expected: 2,
    },
    {
      title: 'the French track when there is no English track',
      input: [
        { index: 0, language: 'spa', codec: 'subrip' },
        { index: 1, language: 'fre', codec: 'subrip' },
      ],
      expected: 1,
    },
    {
      title: 'the first track when neither English nor French exists',
      input: [
        { index: 0, language: 'spa', codec: 'subrip' },
        { index: 1, language: 'ger', codec: 'subrip' },
      ],
      expected: 0,
    },
    {
      title: 'null for an empty list',
      input: [],
      expected: null,
    },
    {
      title: 'the first text track, ignoring image-based tracks',
      input: [
        { index: 0, language: 'eng', codec: 'hdmv_pgs_subtitle' },
        { index: 1, language: 'eng', codec: 'dvd_subtitle' },
        { index: 2, language: 'fre', codec: 'subrip' },
      ],
      expected: 2,
    },
    {
      title: 'a track tagged with a language alias',
      input: [
        { index: 0, language: 'spa', codec: 'subrip' },
        { index: 1, language: 'fra', codec: 'subrip' },
      ],
      expected: 1,
    },
    {
      title: 'null when every track is image-based',
      input: [{ index: 0, language: 'eng', codec: 'hdmv_pgs_subtitle' }],
      expected: null,
    },
  ])('picks $title', ({ input, expected }) => {
    const actual = pickSubtitleTrack(input);

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'the first match for a forced language',
      tracks: [
        { index: 0, language: 'eng', codec: 'subrip' },
        { index: 1, language: 'fre', codec: 'subrip' },
        { index: 2, language: 'fre', codec: 'ass' },
      ],
      language: 'fr',
      expected: 1,
    },
    {
      title: 'a forced language matching a track tagged with an alias',
      tracks: [
        { index: 0, language: 'eng', codec: 'subrip' },
        { index: 1, language: 'fra', codec: 'subrip' },
      ],
      language: 'fre',
      expected: 1,
    },
    {
      title: 'a forced language written as an alias',
      tracks: [
        { index: 0, language: 'fre', codec: 'subrip' },
        { index: 1, language: 'eng', codec: 'subrip' },
      ],
      language: 'en',
      expected: 1,
    },
    {
      title: 'null when the forced language has no track',
      tracks: [{ index: 0, language: 'eng', codec: 'subrip' }],
      language: 'fr',
      expected: null,
    },
    {
      title: 'null when the forced language only has an image-based track',
      tracks: [{ index: 0, language: 'fre', codec: 'dvd_subtitle' }],
      language: 'fr',
      expected: null,
    },
  ])('forces $title', ({ tracks, language, expected }) => {
    const actual = pickSubtitleTrack(tracks, language);

    expect(actual).toEqual(expected);
  });
});
