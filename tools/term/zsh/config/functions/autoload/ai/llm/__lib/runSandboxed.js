import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { _ } from 'golgoth';
import { mkdirp, remove, tmpDirectory, write } from 'firost';

export let __;

const PROFILE_PATH = fileURLToPath(
  new URL('../__data/llm-benchmark.jsonc', import.meta.url),
);

/**
 * Run a program with no network and no access to the files of the owner
 * @param {object} options - Options
 * @param {string} options.runtime - Command line that starts the program, like `node main.js`
 * @param {object} options.files - Map of file name to content, written in the temp directory
 * @param {number} options.timeoutMs - Time after which the program is killed
 * @returns {Promise<object>} The stdout, stderr, exitCode (null when killed) and timedOut flag
 */
export async function runSandboxed({ runtime, files, timeoutMs }) {
  // Not in /dev/shm, which can be mounted noexec and break `go run`
  const directory = tmpDirectory('llm-benchmark', { forceDisk: true });
  try {
    await __.writeFiles(directory, files);
    return await __.execute({ runtime, directory, timeoutMs });
  } finally {
    await remove(directory);
  }
}

__ = {
  /**
   * Write the files in the directory, with the scratch directory of the profile
   * @param {string} directory - Directory to write in
   * @param {object} files - Map of file name to content
   * @returns {Promise<void>}
   */
  async writeFiles(directory, files) {
    await mkdirp(`${directory}/.tmp`);
    await Promise.all(
      _.map(files, (content, name) => write(content, `${directory}/${name}`)),
    );
  },
  /**
   * Run the command in the directory, through `nono wrap` and the profile
   * @param {object} options - Options
   * @param {string} options.runtime - Command line that starts the program
   * @param {string} options.directory - Directory to run in, the only one the program can write to
   * @param {number} options.timeoutMs - Time after which the program is killed
   * @returns {Promise<object>} The stdout, stderr, exitCode and timedOut flag
   */
  execute({ runtime, directory, timeoutMs }) {
    const command = _.chain(runtime).trim().split(/\s+/).value();
    // `wrap` replaces itself with the program, so the pid is the one of the
    // program. It is a group leader, to also reach what the program spawned
    const child = spawn(
      'nono',
      [
        'wrap',
        '--silent',
        '--profile',
        PROFILE_PATH,
        '--allow-cwd',
        '--',
      ].concat(command),
      { cwd: directory, detached: true, stdio: ['ignore', 'pipe', 'pipe'] },
    );

    let stdout = '';
    let stderr = '';
    let timedOut = false;
    child.stdout.on('data', (chunk) => {
      stdout += chunk;
    });
    child.stderr.on('data', (chunk) => {
      stderr += chunk;
    });
    const timer = setTimeout(() => {
      timedOut = true;
      process.kill(-child.pid, 'SIGKILL');
    }, timeoutMs);

    return new Promise((resolve, reject) => {
      child.on('error', reject);
      child.on('close', (exitCode) => {
        clearTimeout(timer);
        resolve({ stdout, stderr, exitCode, timedOut });
      });
    });
  },
};
