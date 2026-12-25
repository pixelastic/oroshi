# Node tools

This file is the rule for the global Node tools of oroshi. Other files point to
it and do not copy it.

The rule covers the npm tools and dependencies of oroshi itself. You can still
run `yarn add` in any other project.

## Where to declare

Declare every npm tool or dependency in the `package.json` of a Yarn workspace,
in the folder of its domain. For example, `markdownlint-cli2` lives in
`tools/_languages/markdown/`.

- List a new workspace in the `workspaces` key of the root `package.json`.
- Declare a command once, in its domain.
- Declare a library (imported by code) in each workspace that imports it.
- Keep the root dependencies to `aberlaas`, `firost`, `golgoth` and `solkan`.
- Do not read the files of a sibling folder. Read your own dependencies or the
  root ones. You can call the commands of a sibling folder through `PATH`.

A library can bring old copies of `firost` or `golgoth` into its workspace.
These copies shadow the root ones. If your workspace imports `firost` or
`golgoth`, declare them in its `package.json` too.

`prettier` is an exception: do not declare it anywhere. `aberlaas` brings the
only copy.

## Which version

Declare an exact version, such as `1.13.0`, with no `^` or `~`.

`live-server` stays on `1.2.1`, because `1.2.2` crashes.

## Which entry point

Each command has one entry point. Only this entry point knows where the tool is
installed. It can point into the folder of another domain.

- By default, write a ZSH autoload function in
  `tools/term/zsh/config/functions/autoload/`.
- If a caller that is not ZSH needs the command, write a script at the top level
  of `scripts/bin/` instead. Give the script a subfolder only if it has
  companion files.
- Do not shadow a function with a script of the same name.
- Before you convert a command, check its callers.

Build the path to the tool from the root of oroshi, so that the command works
from any folder:

```zsh
node-global "$OROSHI_ROOT/tools/basics/serve/node_modules/.bin/live-server" "$@"
```

## How to run on `node-global`

`node-global` runs the global Node of oroshi, whatever Node version the current
project selects. The root `.nvmrc` states the version of the global Node.

- Run JavaScript tools with `node-global`. Do not rely on the `node` of `PATH`.
- Run native binaries and shell tools directly.

A script that does not have the oroshi functions in its `fpath` (for example,
with `zsh -f`) must load `node-global` by its path:

```zsh
autoload -Uz "$ROOT/tools/term/zsh/config/functions/autoload/node/node-global"
node-global "$scriptPath" "$@"
```

## How to install and update

Run these commands from the root of oroshi, then commit `yarn.lock`.

```zsh
yarn install       # After each package.json change
yarn up <package>  # Update a package in every workspace that declares it
```

Do not update `live-server` with `yarn up`.
