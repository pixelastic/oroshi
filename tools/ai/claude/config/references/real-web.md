# Real web

Use a real Chrome, driven through `dev-browser`, when native web tools cannot do
the job. This applies to every agent, subagents included.

## When to use it

Try `WebFetch` and `WebSearch` first. Switch to the real web when one of these
is true:

- A native tool failed or was blocked (403, empty page, anti-bot).
- The task needs interaction: log in, buy, fill a form.
- The user said "real web".

## How it works

Chrome runs outside the sandbox, on **Backstage**. The `dev-browser` daemon runs
inside your sandbox and attaches to that Chrome with
`dev-browser --connect 39222`.

Chrome resolves DNS itself, outside the sandbox, so every site loads. It runs on
a dedicated profile, so cookies and storage carry over between sessions. You
cannot use the everyday Chrome profile of the user, because Chrome refuses a
debugging port on it.

## Helpers

- `real-web-start`: Start Chrome on port 39222. When Chrome already runs, it
  says so and succeeds. Inside the sandbox it starts nothing, and fails when
  Chrome is absent.

`real-web-stop`, `real-web-status` and `real-web-is-running` also exist. They
stop Chrome, print its state and test it. If unsure about flags, run
`<helper> --help`.

Each helper takes `--port N` for a second Chrome. `real-web-start` then also
needs `--profile-dir <folder>`. Attach to that Chrome with
`dev-browser --connect <port>`. The `--force` flag of `real-web-start` restarts
the Chrome, and only works outside the sandbox.

Run `real-web-start` yourself before the first `dev-browser` call. When it fails
inside the sandbox, stop. Ask the user to run the same command, with the same
options, outside the sandbox. Nothing stops at the end of the task: leave Chrome
running.

## Hand-over protocol

Hand over to the user when the task needs a human: a login, a captcha, a
payment. The hand-over is a switch of workspace. Nothing closes or reopens, so
the page stays as you left it.

1. Tell the user what you need from them, and why.
2. Ask them to go to **Backstage**, where the Chrome window is.
3. Wait. Do not touch the page while the user works.
4. When the user says they are done, they come back to **Main**.
5. Resume, and check the page state before the next step.

Repeat as many times as needed.

Never type credentials. Ask the user to log in themselves.

## Payment rule

Never pay. Ask the user for approval before any payment step. Then hand over by
workspace and let the user pay on **Backstage**.

## `dev-browser` gotchas

Run `dev-browser --help` for the API and the current workflow. These points
catch agents out:

- End every statement with a semicolon. Scripts are plain JavaScript, and a
  missing semicolon at a line end breaks the next line.
- Use named pages, so the page survives between scripts. Name your tab after
  your task (`browser.getPage("cart-fnac")`), never `main`. All agents share one
  Chrome and one store of page names.
- Element refs reset on navigation. Take a new `page.snapshot()` after each
  navigation before you use a ref.
- Never run two calls in parallel on the same named page.

## DNS failures

`ERR_NAME_NOT_RESOLVED` does not mean the network is blocked. Chrome resolves
DNS outside the sandbox, so the sandbox cannot cause it. The host name does not
resolve for the user either: the URL has a typo, the site is gone, or the user's
connection is down.

Check the URL first. If it is right, tell the user. Do not switch to another
tool to bypass the error, and do not report a sandbox block.

## Sandbox policy

If the sandbox blocks a path or the network for your own commands, stop and
explain which one. Do not work around it. The user fixes the sandbox.
