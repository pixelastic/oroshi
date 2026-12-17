// Tests of the ZSH problem, run in the sandbox next to answer.zsh. Each rule is
// its own test. The last line of stdout is the result:
// {"passed":n,"total":n}
// The file runs alone in the sandbox, so it imports only Node built-ins
import { spawnSync } from 'node:child_process';

// A script that never ends must not stop the others, nor the whole file
const SCRIPT_TIMEOUT_MS = 5000;
const VIOLATION_EXIT_CODE = 2;

/**
 * Run the script of the answer with a list of arguments. The -f flag skips the
 * startup files, so only the script decides the result
 * @param {string[]} args - Arguments of the script
 * @returns {{code: number|null, stdout: string, stderr: string}} Exit code, stdout and stderr
 */
function run(args) {
  const { status, stdout, stderr } = spawnSync(
    'zsh',
    ['-f', 'answer.zsh', ...args],
    { encoding: 'utf8', timeout: SCRIPT_TIMEOUT_MS },
  );
  return { code: status, stdout: stdout ?? '', stderr: stderr ?? '' };
}

/**
 * Check a run that follows the rules: the expected lines only, and no error
 * @param {string[]} args - Arguments of the script
 * @param {string} [expected] - Expected stdout
 * @returns {boolean} Whether the script accepted the arguments
 */
function accepts(args, expected = '') {
  const { code, stdout, stderr } = run(args);
  return code === 0 && stdout === expected && stderr === '';
}

/**
 * Check a run that breaks a rule: exit code 2 and a message on stderr. The
 * wording of the message does not matter
 * @param {string[]} args - Arguments of the script
 * @returns {boolean} Whether the script rejected the arguments
 */
function rejects(args) {
  const { code, stderr } = run(args);
  return code === VIOLATION_EXIT_CODE && stderr.trim() !== '';
}

const tests = [
  // Each of the three options is enough on its own
  () => accepts(['-a']),
  () => accepts(['-b']),
  () => accepts(['-c']),
  () => accepts(['-a', '-b', '-c']),
  // -z is allowed when -b is not present
  () => accepts(['-a', '-z']),
  // None of -a, -b, -c
  () => rejects([]),
  // A -t does not count as one of the three
  () => rejects(['-t', 'x']),
  // -b and -z together
  () => rejects(['-b', '-z']),
  // The order of the options does not matter
  () => rejects(['-z', '-a', '-b']),
  // A violation prints nothing on stdout, even when there are -t values
  () =>
    [[], ['-t', 'x'], ['-b', '-z', '-t', 'x']].every((args) => {
      const { code, stdout } = run(args);
      return code === VIOLATION_EXIT_CODE && stdout === '';
    }),
  // One -t
  () => accepts(['-a', '-t', 'X'], '1: X\n'),
  // The counter follows the order of the arguments, not the alphabetical order
  () => accepts(['-a', '-t', 'B', '-t', 'A', '-t', 'C'], '1: B\n2: A\n3: C\n'),
  // The values are in upper case, and keep their spaces
  () =>
    accepts(
      ['-c', '-t', 'MiXed', '-t', 'hello world'],
      '1: MIXED\n2: HELLO WORLD\n',
    ),
  // The -t values and the flags can be mixed
  () => accepts(['-t', 'X', '-a', '-t', 'Y', '-c'], '1: X\n2: Y\n'),
];

let passed = 0;
for (const test of tests) {
  try {
    if (test() === true) {
      passed += 1;
    }
  } catch {
    // A test that throws is a failed test
  }
}
console.log(JSON.stringify({ passed, total: tests.length }));
