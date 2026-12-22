# Claude Code colors

Claude Code colors come from two places: the UI theme (`/theme`), and the syntax
highlighting (the `code-syntax` mod).

## UI theme

We have `theme` defined to `custom:oroshi`, itself extending `dark`. The
definition is `./src/oroshi.json` which gets translated to `./dist/oroshi.json`
through `./generate-theme`.

## Syntax highlighting

Claude has no settings to change syntax highlighting. The `../mods/code-syntax/`
mod draws code blocks, the diffs of `Edit` and `Write`, and new files itself.

`../mods/code-syntax/code-syntax.jsonc` maps each highlight.js scope to a Neovim
highlight group. The group names the color, so changing a Neovim syntax rule
updates Claude too. The mod reads the colors once, so a change applies to the
next session.

The `tree` language is a custom grammar, in
`../mods/code-syntax/hooks/treeGrammar.js`.

The `/diff` panel, permission prompts, file previews and inline code keep the
native colors.
