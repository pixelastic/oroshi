## Toolchains

Each language has test and lint commands (documentation in `docs/toolchain/`).
Run them with a file path: `<command> <filepath>`. Test files live in
`__tests__` directories.

| Language | Test          | Lint            |
| -------- | ------------- | --------------- |
| bats     |               | `bats-lint`     |
| go       | `go-test`     | `go-lint`       |
| js       | `js-test`     | `js-lint`       |
| json     |               | `json-lint`     |
| lua      | `lua-test`    | `lua-lint`      |
| markdown |               | `markdown-lint` |
| python   | `python-test` | `python-lint`   |
| svg      |               | `svg-lint`      |
| toml     |               | `toml-lint`     |
| xml      |               | `xml-lint`      |
| yml      |               | `yml-lint`      |
| zsh      | `zsh-test`    | `zsh-lint`      |

Domains, languages: `go`, `js`, `lua`, `python`, `node`, `zsh`. Before using a
domain, read `~/.claude/references/<domain>.md`.

## Code

- DO: Prefer ZSH or JS for scripts; use Python only when there is no other
  choice.
- DO NOT: Run `python3` in Bash commands, not even for no-op checks
  (`--version`, `-c 1`, empty heredoc), unless the task itself is Python
- DO: Use `jq`/`jo` for JSON parsing in shell, never Python
- DO: Use dedicated `/{lang}-writer` skill if one exists
- DO: Fetch up-to-date documentation (using Context7 MCP) before writing code
- DO: When editing code, preserve its comments. When deleting code, delete its
  comments with it.

## Plan

- Run `plan-directory` to find the PRD and issues for a given worktree

## Clipboard

- DO: When asked to put something in the clipboard, use the `clipboard-write`
  command.
- DO NOT: use `xclip`, `xsel`, `pbcopy`, or `wl-copy` directly.

## Helpers

Helpers exist for the domains below. Prefer them over raw commands and MCP
servers. Before using a domain, read `~/.claude/references/<domain>.md`.

For a domain without a reference, run `helper-list <domain>`.

Domains, APIs and SaaS (documentation in `docs/api/`): `git-github`, `gmail`,
`gcal`, `gdoc`, `gslide`, `gsheet`, `confluence`, `notion`, `airtable`, `make`,
`fly`, `circleci`, `slack`, `bluesky`, `youtube`, `spotify`

Domains, local and misc: `git`, `docker`, `yarn`, `npm`, `img`, `video`,
`audio`, `pdf`, `ebook`, `json`, `kitty`, `network`, `process`

## Throw-away scripts

Use the `/debug-script` skill when writing complex or multi-step Bash commands.
