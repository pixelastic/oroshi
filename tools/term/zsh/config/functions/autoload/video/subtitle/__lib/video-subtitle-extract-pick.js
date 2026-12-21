import { text } from 'node:stream/consumers';
import { pickSubtitleTrack } from './pickSubtitleTrack.js';

const tracks = JSON.parse(await text(process.stdin));
const track = pickSubtitleTrack(tracks, process.argv[2] || undefined);
// Print nothing when no track fits
if (track) {
  console.log(JSON.stringify(track));
}
