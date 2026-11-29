import { _ } from 'golgoth';

/**
 * List the subtitle tracks of a video
 * @param {object} probe - ffprobe JSON output, with its streams
 * @returns {object[]} One entry per subtitle track: index (among subtitle
 * tracks), language, title and codec
 */
export function listSubtitles(probe) {
  return _.chain(probe.streams)
    .filter({ codec_type: 'subtitle' })
    .map((stream, index) => ({
      index,
      language: _.get(stream, 'tags.language', 'und'),
      title: _.get(stream, 'tags.title', ''),
      codec: stream.codec_name,
    }))
    .value();
}
