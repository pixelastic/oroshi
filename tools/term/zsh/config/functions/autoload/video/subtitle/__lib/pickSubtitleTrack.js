import { _ } from 'golgoth';
import { resolveLanguage } from '../../../audio/subtitle/__lib/resolveLanguage.js';

export let __;

// Image-based codecs that ffmpeg cannot convert to srt
const imageCodecs = ['hdmv_pgs_subtitle', 'dvd_subtitle'];

/**
 * Pick the subtitle track to extract from a video
 * @param {object[]} tracks - Subtitle tracks, as returned by listSubtitles
 * @param {string} [language] - Wanted language code, like fr or en
 * @returns {object|null} The chosen track, or null if none fits
 */
export function pickSubtitleTrack(tracks, language) {
  const candidates = _.reject(tracks, ({ codec }) =>
    _.includes(imageCodecs, codec),
  );

  if (!language) {
    return _.head(candidates) ?? null;
  }

  return __.findByLanguage(candidates, language) ?? null;
}

__ = {
  /**
   * Find the first track matching a language, whichever alias the track uses
   * @param {object[]} tracks - Subtitle tracks
   * @param {string} code - Language code, like fr or en
   * @returns {object|undefined} The first matching track
   */
  findByLanguage(tracks, code) {
    const { tag } = resolveLanguage(code);
    return _.find(tracks, (track) => {
      try {
        return resolveLanguage(track.language).tag === tag;
      } catch {
        // Languages we do not know cannot match
        return false;
      }
    });
  },
};
