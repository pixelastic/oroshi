import crypto from 'node:crypto';

export let __;

/**
 * Generate the ports of a range, in the order a daemon should try them
 * The first port is picked from a hash of the seed, so different seeds start
 * in different places. The next ports follow, wrapping around the range. They
 * are generated one at a time, as a taken port is rare
 * @param {object} options - Options
 * @param {string} options.seed - What identifies the daemon, such as a path
 * @param {number} options.min - First port of the range, included
 * @param {number} options.max - Last port of the range, included
 * @yields {number} Each port of the range once, starting from the hashed one
 */
export function* generatePorts({ seed, min, max }) {
  const size = max - min + 1;
  const start = __.hash(seed) % size;

  for (let index = 0; index < size; index++) {
    yield min + ((start + index) % size);
  }
}

__ = {
  /**
   * Hash a string to an unsigned 32-bit integer
   * sha1 spreads similar paths (/a/project1, /a/project2) evenly, where a sum
   * of char codes would put them next to each other
   * @param {string} seed - String to hash
   * @returns {number} Integer between 0 and 2^32 - 1
   */
  hash(seed) {
    return crypto.createHash('sha1').update(seed).digest().readUInt32BE(0);
  },
};
