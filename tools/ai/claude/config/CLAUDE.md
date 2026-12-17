## Code

- DO: Prefer ZSH or JS for scripts; use Python only when there is no other
  choice.
- DO NOT: Run `python3` in Bash commands, not even for no-op checks
  (`--version`, `-c 1`, empty heredoc), unless the task itself is Python
- DO: Use `jq`/`jo` for JSON parsing in shell, never Python
- DO: Use dedicated `/{lang}-writer` skill if one exists
- DO: Fetch up-to-date documentation (using DocSearch MCP) before writing code
- DO: When editing code, preserve its comments. When deleting code, delete its
  comments with it.

- DO: Read `~/.oroshi/tools/basics/directories/README.md` to choose where to put
  installed software (`opt`, `clone`, `dev`)

Each language has `*-lint` and potentially `*-test` commands. Run them with a
file path: `<command> <filepath>`.

| Language | Test          | Lint            |
| -------- | ------------- | --------------- |
| go       | `go-test`     | `go-lint`       |
| js       | `js-test`     | `js-lint`       |
| lua      | `lua-test`    | `lua-lint`      |
| python   | `python-test` | `python-lint`   |
| zsh      | `zsh-test`    | `zsh-lint`      |
| bats     |               | `bats-lint`     |
| json     |               | `json-lint`     |
| markdown |               | `markdown-lint` |
| svg      |               | `svg-lint`      |
| toml     |               | `toml-lint`     |
| xml      |               | `xml-lint`      |
| yml      |               | `yml-lint`      |

## Web

- DO: Use `WebFetch` and `WebSearch` first. If they fail, are blocked, or the
  task needs interaction, read `~/.claude/references/real-web.md`.

## Plan

- Run `plan-directory` to find the PRD and issues for a given worktree

## Spinoffs

When a task is too big for the main session, we may externalize it to one of the
following spinoffs:

I can ask you to create one of the following:

- A `/sidequest` to work on a large task that requires its own PRD, worktree and
  kitty tab.
- A `/worker` to work on a small task in its own kitty tab, then report its
  findings.
- A `/tangent` to discuss a specific question and report its conclusion.

## Helpers

Prefer focused helpers of the following domains rather than raw commands:

- APIS: `github`, `gmail`, `gcal`, `gdoc`, `gslide`, `gsheet`, `confluence`,
  `notion`, `airtable`, `make`, `fly`, `circleci`, `bluesky`, `youtube`.
- Misc: `git`, `docker`, `yarn`, `npm`, `img`, `video`, `audio`, `pdf`, `ebook`,
  `json`, `kitty`, `network`, `process`, `spotify`, `clipboard`

Check details of all available commands with:
`~/.claude/references/<domain>.md`. For a domain without a reference, run
`helper-list <domain>`.

## Throw-away scripts

Use the `/debug-script` skill when writing complex or multi-step Bash commands.
