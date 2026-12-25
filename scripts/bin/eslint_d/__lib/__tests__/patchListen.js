import net from 'node:net';
import { _ } from 'golgoth';
import { patchListen } from '../patchListen.js';

describe('patchListen', () => {
  const servers = [];
  const blockers = [];

  /**
   * Build a server class whose listen is patched, without touching net.Server
   * @param {Function} ports - Returns the candidate ports, in order
   * @returns {Function} Server class
   */
  function patchedServer(ports) {
    class PatchedServer extends net.Server {}
    patchListen(PatchedServer.prototype, ports);
    return PatchedServer;
  }

  /**
   * Listen with a server and wait for it to be listening
   * @param {net.Server} server - Server to start
   * @param {Array} args - Arguments of listen
   * @returns {Promise<number>} The port the server listens on
   */
  function listenAndWait(server, ...args) {
    servers.push(server);
    return new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(...args, () => resolve(server.address().port));
    });
  }

  /**
   * Occupy a port with a plain server
   * @param {number} port - Port to occupy
   * @returns {Promise<void>}
   */
  async function occupy(port) {
    const blocker = new net.Server();
    blockers.push(blocker);
    await listenAndWait(blocker, port, '127.0.0.1');
  }

  /**
   * Find a free port, to build the candidate list from
   * @returns {Promise<number>} A free port
   */
  async function findFreePort() {
    const probe = new net.Server();
    // The nono sandbox refuses listen(0), so we pick a port in the range it
    // allows, and leave room above it for the next candidates
    const port = _.random(40000, 40900);
    try {
      await listenAndWait(probe, port, '127.0.0.1');
    } catch {
      return findFreePort();
    }
    await new Promise((resolve) => probe.close(resolve));
    return port;
  }

  afterEach(async () => {
    await Promise.all(
      [...servers, ...blockers].map((server) => {
        return new Promise((resolve) => {
          server.listening ? server.close(resolve) : resolve();
        });
      }),
    );
    servers.length = 0;
    blockers.length = 0;
  });

  it('listens on the first candidate when asked for port 0', async () => {
    const first = await findFreePort();
    const Server = patchedServer(() => [first, first + 1]);

    const actual = await listenAndWait(new Server(), 0, '127.0.0.1');

    expect(actual).toBe(first);
  });

  it('listens on the next candidate when the first is in use', async () => {
    const first = await findFreePort();
    await occupy(first);
    const Server = patchedServer(() => [first, first + 1, first + 2]);

    const actual = await listenAndWait(new Server(), 0, '127.0.0.1');

    expect(actual).toBe(first + 1);
  });

  it('calls the listening callback exactly once', async () => {
    const first = await findFreePort();
    await occupy(first);
    const Server = patchedServer(() => [first, first + 1]);
    const callback = vi.fn();
    const server = new Server();
    servers.push(server);

    await new Promise((resolve) => {
      server.listen(0, '127.0.0.1', () => {
        callback();
        resolve();
      });
    });

    expect(callback).toHaveBeenCalledTimes(1);
  });

  it('emits EADDRINUSE when every candidate is in use', async () => {
    const first = await findFreePort();
    await occupy(first);
    await occupy(first + 1);
    const Server = patchedServer(() => [first, first + 1]);

    let actual = null;
    try {
      await listenAndWait(new Server(), 0, '127.0.0.1');
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'EADDRINUSE');
  });

  it('keeps the requested port when it is not 0', async () => {
    const requested = await findFreePort();
    const Server = patchedServer(() => [requested + 10]);

    const actual = await listenAndWait(new Server(), requested, '127.0.0.1');

    expect(actual).toBe(requested);
  });
});
