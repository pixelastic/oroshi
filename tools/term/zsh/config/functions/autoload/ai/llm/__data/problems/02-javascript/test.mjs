// Tests of the JavaScript problem, run in the sandbox next to answer.mjs. Each
// rule is its own test. The last line of stdout is the result:
// {"passed":n,"total":n}
// The file runs alone in the sandbox, so it imports no dependency
const TASK_COUNT = 5;
const DELAY_MS = 30;
// A test that never ends must not stop the others, nor the whole file
const TEST_TIMEOUT_MS = 3000;

/**
 * Wait for a number of milliseconds
 * @param {number} ms - Duration
 * @returns {Promise<void>} Resolves after the duration
 */
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

/**
 * Build the fake tasks. They all wait the same duration by default, so that
 * only the rule under test changes what happens
 * @param {object} [options] - Options
 * @param {Function} [options.failures] - Number of failed calls of a task, from its index. Infinity for a task that never succeeds
 * @param {Function} [options.delay] - Duration of a call of a task, from its index
 * @returns {{tasks: Function[], calls: number[], errors: Error[], active: {peak: number}}} The tasks, the call count of each, the error of each, and the peak of calls running at the same time
 */
function createTasks({
  failures = () => 0,
  delay = () => DELAY_MS,
} = {}) {
  const calls = Array.from({ length: TASK_COUNT }, () => 0);
  const errors = Array.from(
    { length: TASK_COUNT },
    (_, index) => new Error(`task ${index} failed`),
  );
  const active = { running: 0, peak: 0 };
  const tasks = calls.map((_, index) => async () => {
    calls[index] += 1;
    active.running += 1;
    active.peak = Math.max(active.peak, active.running);
    await sleep(delay(index));
    active.running -= 1;
    if (calls[index] <= failures(index)) {
      throw errors[index];
    }
    return `value ${index}`;
  });
  return { tasks, calls, errors, active };
}

/**
 * Check the shape of a result
 * @param {object} result - Result of a task
 * @param {string} status - Expected status
 * @returns {boolean} Whether the result has this status
 */
const hasStatus = (result, status) => result?.status === status;

/**
 * List the values that the fake tasks resolve with
 * @param {number} count - Number of tasks
 * @returns {string[]} One value per task, in order
 */
const values = (count) => Array.from({ length: count }, (_, i) => `value ${i}`);

/**
 * Compare two JSON-serializable values
 * @param {*} actual - Value under test
 * @param {*} expected - Expected value
 * @returns {boolean} Whether both have the same JSON
 */
const same = (actual, expected) =>
  JSON.stringify(actual) === JSON.stringify(expected);

let runAll = null;
try {
  ({ runAll } = await import('./answer.mjs'));
} catch {
  runAll = null;
}

const tests = [
  // The function is exported
  () => typeof runAll === 'function',
  // Every task succeeds
  async () => {
    const { tasks } = createTasks();
    const results = await runAll(tasks, 2);
    return (
      results.length === TASK_COUNT &&
      results.every((result) => hasStatus(result, 'ok')) &&
      same(
        results.map(({ value }) => value),
        values(TASK_COUNT),
      )
    );
  },
  // The first tasks finish last
  async () => {
    const { tasks } = createTasks({
      delay: (index) => (TASK_COUNT - index) * DELAY_MS,
    });
    const results = await runAll(tasks, 0);
    return same(
      results.map(({ value }) => value),
      values(TASK_COUNT),
    );
  },
  // A task that fails twice succeeds on its third call
  async () => {
    const { tasks, calls } = createTasks({ failures: () => 2 });
    const results = await runAll(tasks, 2);
    return (
      results.every((result) => hasStatus(result, 'ok')) &&
      same(
        results.map(({ value }) => value),
        values(TASK_COUNT),
      ) &&
      calls.every((count) => count === 3)
    );
  },
  // A task that always fails is called maxRetries + 1 times
  async () => {
    const { tasks, calls } = createTasks({ failures: () => Infinity });
    await runAll(tasks, 2).catch(() => {});
    return calls.every((count) => count === 3);
  },
  // A failed result holds the error of the last attempt
  async () => {
    const { tasks, errors } = createTasks({ failures: () => Infinity });
    const results = await runAll(tasks, 1).catch(() => []);
    return (
      results.length === TASK_COUNT &&
      results.every((result, index) => result.error === errors[index])
    );
  },
  // A task that succeeds is called once
  async () => {
    const { tasks, calls } = createTasks();
    await runAll(tasks, 3);
    return calls.every((count) => count === 1);
  },
  // Without retries, a task is called once
  async () => {
    const { tasks, calls } = createTasks({ failures: () => Infinity });
    await runAll(tasks, 0).catch(() => {});
    return calls.every((count) => count === 1);
  },
  // One task fails for good, the others still succeed
  async () => {
    const { tasks } = createTasks({
      failures: (index) => (index === 2 ? Infinity : 0),
    });
    const results = await runAll(tasks, 2);
    return (
      results.length === TASK_COUNT &&
      results.filter((result) => hasStatus(result, 'failed')).length === 1 &&
      results.filter((result) => hasStatus(result, 'ok')).length ===
        TASK_COUNT - 1
    );
  },
  // All the tasks run at the same time
  async () => {
    const { tasks, active } = createTasks();
    await runAll(tasks, 0);
    return active.peak === TASK_COUNT;
  },
];

/**
 * Run one test, which fails on an error or on a timeout
 * @param {Function} test - Test that returns true on success
 * @returns {Promise<boolean>} Whether the test passed
 */
async function run(test) {
  let timer = null;
  const timeout = new Promise((resolve) => {
    timer = setTimeout(resolve, TEST_TIMEOUT_MS, false);
  });
  try {
    return (await Promise.race([Promise.resolve().then(test), timeout])) === true;
  } catch {
    return false;
  } finally {
    clearTimeout(timer);
  }
}

let passed = 0;
for (const test of tests) {
  if (await run(test)) {
    passed += 1;
  }
}
console.log(JSON.stringify({ passed, total: tests.length }));
