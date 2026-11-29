import { listSubtitles } from '../listSubtitles.js';

describe('listSubtitles', () => {
  it.each([
    {
      title: 'subtitle streams only, indexed among subtitles',
      input: {
        streams: [
          { codec_type: 'video', codec_name: 'h264' },
          { codec_type: 'audio', codec_name: 'aac' },
          {
            codec_type: 'subtitle',
            codec_name: 'subrip',
            tags: { language: 'fre', title: 'Français' },
          },
          {
            codec_type: 'subtitle',
            codec_name: 'ass',
            tags: { language: 'eng', title: 'English' },
          },
        ],
      },
      expected: [
        { index: 0, language: 'fre', title: 'Français', codec: 'subrip' },
        { index: 1, language: 'eng', title: 'English', codec: 'ass' },
      ],
    },
    {
      title: 'und and an empty title without tags',
      input: { streams: [{ codec_type: 'subtitle', codec_name: 'srt' }] },
      expected: [{ index: 0, language: 'und', title: '', codec: 'srt' }],
    },
    {
      title: 'an empty list without streams',
      input: {},
      expected: [],
    },
  ])('returns $title', ({ input, expected }) => {
    const actual = listSubtitles(input);

    expect(actual).toEqual(expected);
  });
});
