// Preload of the eslint_d daemon, loaded with NODE_OPTIONS=--import
// In the nono sandbox, the daemon cannot listen on port 0 (random port): nono
// only allows a listed range of ports. This file makes the daemon pick its port
// in that range instead, from a hash of the project
// See ../eslint_d for why, and when to remove it
import net from 'node:net';
import { generatePorts } from './generatePorts.js';
import { patchListen } from './patchListen.js';

// Keep this range equal to network.open_port_range in the nono profile. The
// ../eslint_d wrapper documents this same range, keep both in sync
const PORT_MIN = 40000;
const PORT_MAX = 40999;

const { ESLINT_D_PORT_SEED } = process.env;

if (ESLINT_D_PORT_SEED) {
  patchListen(net.Server.prototype, () => {
    return generatePorts({
      seed: ESLINT_D_PORT_SEED,
      min: PORT_MIN,
      max: PORT_MAX,
    });
  });
}
