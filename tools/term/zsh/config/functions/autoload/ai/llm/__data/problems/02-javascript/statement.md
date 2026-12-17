Write a JavaScript function `runAll(tasks, maxRetries)`.

- `tasks` is an array of 5 asynchronous functions. Each one takes no argument
  and returns a promise
- `maxRetries` is a number, `0` or more
- `runAll` starts all the tasks in parallel, at the same time
- A task that fails (its promise rejects) is called again, up to `maxRetries`
  times. A task is called at most `maxRetries + 1` times. A task that succeeds
  is not called again
- A task that still fails after its last retry is definitely failed. That never
  makes the other tasks fail, and never makes `runAll` reject
- `runAll` returns a promise of an array of 5 results, in the order of `tasks`,
  whatever the order in which the tasks finish. Each result is one of:
  - `{ status: "ok", value }`, where `value` is what the task resolved with
  - `{ status: "failed", error }`, where `error` is what the last attempt
    rejected with

Export the function as a named export of an ES module:
`export async function runAll(tasks, maxRetries) { ... }`. Do not use any
dependency.

Answer with the code of the module only. Do not add any text before or after it.
