import { spawn } from 'node:child_process';

export let __;

/**
 * Send a prompt to a Model through the llm-prompt command, with its stats
 * llm-prompt is a ZSH function, so it runs in a ZSH child process
 * @param {object} options - Options
 * @param {string} options.path - Full path of the Model, like groq/openai/gpt-oss-120b
 * @param {string} options.prompt - Prompt to send
 * @param {number} options.timeoutMs - Time after which the call is killed
 * @returns {Promise<{answer: string, stats: object|null, timedOut: boolean, truncated: boolean}>} The reply and the stats of the call, and whether the reply was cut off at the token limit. A call that times out has an empty answer and no stats
 */
export function promptModel({ path, prompt, timeoutMs }) {
  // The child is a group leader, so the timeout also reaches what it spawned
  const child = __.spawn(
    'zsh',
    [
      '-c',
      'llm-prompt "$@"',
      'llm-prompt',
      '--model',
      path,
      '--json',
      '--stats',
    ],
    { detached: true, stdio: ['pipe', 'pipe', 'pipe'] },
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
  child.stdin.on('error', () => {});
  child.stdin.end(prompt);

  return new Promise((resolve, reject) => {
    child.on('error', reject);
    child.on('close', (exitCode) => {
      clearTimeout(timer);
      if (timedOut) {
        resolve({ answer: '', stats: null, timedOut, truncated: false });
        return;
      }
      if (exitCode !== 0) {
        reject(
          new Error(stderr.trim() || `llm-prompt failed with ${exitCode}`),
        );
        return;
      }
      try {
        const { response, stats, truncated = false } = JSON.parse(stdout);
        resolve({ answer: response, stats, timedOut, truncated });
      } catch {
        reject(new Error(`llm-prompt printed no JSON: ${stdout.trim()}`));
      }
    });
  });
}

__ = {
  spawn,
};
