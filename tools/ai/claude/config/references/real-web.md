# Real web

Use a real Chrome, driven through `dev-browser`, when native web tools cannot do
the job. This applies to every agent, subagents included.

## When to use it

Try `WebFetch` and `WebSearch` first. Switch to the real web when one of these
is true:

- A native tool failed or was blocked (403, empty page, anti-bot).
- The task needs interaction: log in, buy, fill a form.
- The user said "real web".

## Helpers

The browser runs headed, in a virtual screen, so no window appears on the
desktop.

- `real-web-start`: Start the virtual screen and the browser daemon on it
- `real-web-stop`: Stop the browser daemon and the virtual screen
- `real-web-show`: Close the hidden Chrome, reopen the same page on the real
  screen
- `real-web-hide`: Close the visible Chrome, reopen the same page in the virtual
  screen

Run `real-web-start` before the first `dev-browser` call. Run `real-web-stop`
when the task is done. If unsure about flags, run `<helper> --help`.

Both modes share one profile, so cookies and storage carry over.

## Hand-over protocol

Hand over to the user when the task needs a human: a login, a captcha, a
payment.

1. Tell the user what you need from them, and why.
2. Run `real-web-show`. The user lands on the page where you stopped.
3. Wait. Do not touch the page while the user works.
4. When the user says they are done, run `real-web-hide`.
5. Resume, and check the page state before the next step.

Repeat as many times as needed.

Never type credentials. Ask the user to log in themselves.

## Payment rule

Never pay. Ask the user for approval before any payment step. Then hand over
with `real-web-show` and let the user pay.

## `dev-browser` gotchas

Run `dev-browser --help` for the API and the current workflow. These points
catch agents out:

- End every statement with a semicolon. Scripts are plain JavaScript, and a
  missing semicolon at a line end breaks the next line.
- Use named pages (`browser.getPage("main")`), so the page survives between
  scripts.
- Element refs reset on navigation. Take a new `page.snapshot()` after each
  navigation before you use a ref.
- Never run two calls in parallel on the same named page.

## Sandbox policy

If the sandbox blocks a path, the network or the display, stop and explain which
one. Do not work around it. The user fixes the sandbox.

## Known risk

A cart kept in a session cookie (no expiry date) may be lost when Chrome closes
during a hand-over. After a hand-over, check that the cart is still there.
