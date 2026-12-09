import net from 'node:net';

export let __;

/**
 * Make listen(0) pick its port from a list of candidates, instead of the OS
 * The first candidate that is free wins. A listen on any other port is left
 * untouched
 * @param {object} prototype - Prototype of the server class to patch
 * @param {Function} generatePorts - Returns the candidate ports, in order
 */
export function patchListen(prototype, generatePorts) {
  const originalListen = prototype.listen;

  prototype.listen = function listen(...args) {
    if (args[0] !== 0) {
      return originalListen.apply(this, args);
    }
    const [, ...listenArgs] = args;
    __.listenOnFreePort(this, originalListen, generatePorts, listenArgs);
    return this;
  };
}

__ = {
  /**
   * Listen on the first free candidate port
   * Free ports are found with throwaway servers rather than by retrying on
   * the real server: a retry would show the failed attempts to the error
   * listeners of the real server
   * @param {object} server - The server to start
   * @param {Function} originalListen - Unpatched listen of the server class
   * @param {Function} generatePorts - Returns the candidate ports, in order
   * @param {Array} listenArgs - Arguments of listen, without the port
   */
  async listenOnFreePort(server, originalListen, generatePorts, listenArgs) {
    const host = typeof listenArgs[0] === 'string' ? listenArgs[0] : undefined;
    const freePort = await __.findFreePort(generatePorts(), host);

    // When no port is free, listening on the first one gives the real
    // EADDRINUSE error to the listeners of the server
    originalListen.call(
      server,
      freePort ?? generatePorts()[Symbol.iterator]().next().value,
      ...listenArgs,
    );
  },
  /**
   * Find the first candidate port that is free
   * @param {Iterable<number>} ports - Candidate ports, in order
   * @param {string} [host] - Host the real server will listen on
   * @returns {Promise<number|undefined>} The free port, if there is one
   */
  async findFreePort(ports, host) {
    for (const port of ports) {
      if (await __.isFree(port, host)) {
        return port;
      }
    }
    return undefined;
  },
  /**
   * Check if a port is free, by listening on it and closing right after
   * @param {number} port - Port to check
   * @param {string} [host] - Host to listen on
   * @returns {Promise<boolean>} True when the port is free
   */
  isFree(port, host) {
    return new Promise((resolve) => {
      const probe = new net.Server();
      probe.once('error', () => resolve(false));
      probe.listen(port, host, () => probe.close(() => resolve(true)));
    });
  },
};
