import { text } from 'node:stream/consumers';
import { listSubtitles } from './listSubtitles.js';

const probe = JSON.parse(await text(process.stdin));
console.log(JSON.stringify(listSubtitles(probe)));
