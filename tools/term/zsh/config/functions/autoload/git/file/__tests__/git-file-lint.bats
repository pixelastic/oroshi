bats_load_library 'helper'

setup() {
  bats_git_dir 'my-repo'
}

# ─── RETURN EARLY ─────────────────────────────────────────────────────────────

@test "exits 0 when working tree is clean" {
  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "exits 0 when all dirty files are deleted" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  rm "$BATS_GIT_DIR/script.zsh"

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

# ─── BATS ─────────────────────────────────────────────────────────────────────

@test "exits 0 when is-bats true and bats-lint has no errors" {
  echo 'content' > "$BATS_GIT_DIR/test.bats"
  bats_git add test.bats
  bats_git commit --quiet -m "add test.bats"
  echo 'changed' >> "$BATS_GIT_DIR/test.bats"

  is-bats() { return 0; }
  bats-lint() { printf ''; }
  bats_mock is-bats bats-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows BATS header and stylish output when is-bats true and bats-lint has errors" {
  echo 'content' > "$BATS_GIT_DIR/test.bats"
  bats_git add test.bats
  bats_git commit --quiet -m "add test.bats"
  echo 'changed' >> "$BATS_GIT_DIR/test.bats"

  is-bats() { return 0; }
  bats-lint() {
    printf 'test.bats\n  1:1  error  use bats_run_zsh  noRunZsh\n'
    return 1
  }
  bats_mock is-bats bats-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── BATS ──" ]]
  [[ "$output" == *"1:1  error  use bats_run_zsh  noRunZsh"* ]]
}

@test "calls bats-lint without --json flag when dirty bats files are found" {
  echo 'content' > "$BATS_GIT_DIR/test.bats"
  bats_git add test.bats
  bats_git commit --quiet -m "add test.bats"
  echo 'changed' >> "$BATS_GIT_DIR/test.bats"

  is-bats() { return 0; }
  bats-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.bats-lint-args"
    printf ''
  }
  bats_mock is-bats bats-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$(< "$BATS_TMP_DIR/.bats-lint-args")" != *"--json"* ]]
}

@test "exits 0 when is-bats is false for all dirty files" {
  echo 'content' > "$BATS_GIT_DIR/test.bats"
  bats_git add test.bats
  bats_git commit --quiet -m "add test.bats"
  echo 'changed' >> "$BATS_GIT_DIR/test.bats"

  is-bats() { return 1; }
  bats_mock is-bats

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

# ─── ZSH ──────────────────────────────────────────────────────────────────────

@test "exits 0 when is-zsh true and zsh-lint has no errors" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"

  is-zsh() { return 0; }
  zsh-lint() { printf ''; }
  bats_mock is-zsh zsh-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows ZSH header and stylish output when is-zsh true and zsh-lint has errors" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"

  is-zsh() { return 0; }
  zsh-lint() {
    printf 'script.zsh\n  2:1  error  group locals  noGroupedLocals\n'
    return 1
  }
  bats_mock is-zsh zsh-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── ZSH ──" ]]
  [[ "$output" == *"2:1  error  group locals  noGroupedLocals"* ]]
}

@test "exits 0 when is-zsh is false for all dirty files" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"

  is-zsh() { return 1; }
  bats_mock is-zsh

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "calls zsh-lint with --fix and without --json flag when dirty zsh files are found" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"

  is-zsh() { return 0; }
  zsh-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.zsh-lint-args"
    printf ''
  }
  bats_mock is-zsh zsh-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.zsh-lint-args"
  [[ "$(< "$BATS_TMP_DIR/.zsh-lint-args")" != *"--json"* ]]
}

# ─── JS ───────────────────────────────────────────────────────────────────────

@test "exits 0 when is-js true and js-lint has no output" {
  echo 'const x = 1' > "$BATS_GIT_DIR/script.js"
  bats_git add script.js
  bats_git commit --quiet -m "add script.js"
  echo 'changed' >> "$BATS_GIT_DIR/script.js"

  is-js() { return 0; }
  js-lint() { printf ''; }
  bats_mock is-js js-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows JS header and errors when is-js true and js-lint has output" {
  echo 'const x = 1' > "$BATS_GIT_DIR/script.js"
  bats_git add script.js
  bats_git commit --quiet -m "add script.js"
  echo 'changed' >> "$BATS_GIT_DIR/script.js"

  is-js() { return 0; }
  js-lint() {
    printf 'script.js\n  1:1  error  x is defined but never used  no-unused-vars\n'
    return 1
  }
  bats_mock is-js js-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── JS ──" ]]
  [[ "$output" =~ script.js ]]
}

@test "calls js-lint with --fix flag when dirty js files are found" {
  echo 'const x = 1' > "$BATS_GIT_DIR/script.js"
  bats_git add script.js
  bats_git commit --quiet -m "add script.js"
  echo 'changed' >> "$BATS_GIT_DIR/script.js"

  is-js() { return 0; }
  js-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.js-lint-args"
    printf ''
  }
  bats_mock is-js js-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.js-lint-args"
}

@test "exits 0 when is-js is false for all dirty files" {
  echo 'const x = 1' > "$BATS_GIT_DIR/script.js"
  bats_git add script.js
  bats_git commit --quiet -m "add script.js"
  echo 'changed' >> "$BATS_GIT_DIR/script.js"

  is-js() { return 1; }
  bats_mock is-js

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

# ─── PYTHON ───────────────────────────────────────────────────────────────────

@test "exits 0 when is-python true and python-lint has no output" {
  echo 'x = 1' > "$BATS_GIT_DIR/script.py"
  bats_git add script.py
  bats_git commit --quiet -m "add script.py"
  echo 'changed' >> "$BATS_GIT_DIR/script.py"

  is-python() { return 0; }
  python-lint() { printf ''; }
  bats_mock is-python python-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows Python header and errors when is-python true and python-lint has output" {
  echo 'x = 1' > "$BATS_GIT_DIR/script.py"
  bats_git add script.py
  bats_git commit --quiet -m "add script.py"
  echo 'changed' >> "$BATS_GIT_DIR/script.py"

  is-python() { return 0; }
  python-lint() {
    printf 'script.py:1:1: E501 line too long\n'
    return 1
  }
  bats_mock is-python python-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── Python ──" ]]
  [[ "$output" =~ script.py ]]
}

@test "exits 0 when is-python is false for all dirty files" {
  echo 'x = 1' > "$BATS_GIT_DIR/script.py"
  bats_git add script.py
  bats_git commit --quiet -m "add script.py"
  echo 'changed' >> "$BATS_GIT_DIR/script.py"

  is-python() { return 1; }
  bats_mock is-python

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "calls python-lint with --fix flag when dirty python files are found" {
  echo 'x = 1' > "$BATS_GIT_DIR/script.py"
  bats_git add script.py
  bats_git commit --quiet -m "add script.py"
  echo 'changed' >> "$BATS_GIT_DIR/script.py"

  is-python() { return 0; }
  python-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.python-lint-args"
    printf ''
  }
  bats_mock is-python python-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.python-lint-args"
}

# ─── GO ──────────────────────────────────────────────────────────────────────

@test "exits 0 when is-go true and go-lint has no errors" {
  echo 'package main' > "$BATS_GIT_DIR/main.go"
  bats_git add main.go
  bats_git commit --quiet -m "add main.go"
  echo 'changed' >> "$BATS_GIT_DIR/main.go"

  is-go() { return 0; }
  go-lint() { printf ''; }
  bats_mock is-go go-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows Go header and stylish output when is-go true and go-lint has errors" {
  echo 'package main' > "$BATS_GIT_DIR/main.go"
  bats_git add main.go
  bats_git commit --quiet -m "add main.go"
  echo 'changed' >> "$BATS_GIT_DIR/main.go"

  is-go() { return 0; }
  go-lint() {
    printf 'main.go\n  3:1  warn  var x is unused  unused\n'
    return 1
  }
  bats_mock is-go go-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── Go ──" ]]
  [[ "$output" =~ "var x is unused" ]]
}

@test "exits 0 when is-go is false for all dirty files" {
  echo 'package main' > "$BATS_GIT_DIR/main.go"
  bats_git add main.go
  bats_git commit --quiet -m "add main.go"
  echo 'changed' >> "$BATS_GIT_DIR/main.go"

  is-go() { return 1; }
  bats_mock is-go

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "calls go-lint with --fix flag when dirty go files are found" {
  echo 'package main' > "$BATS_GIT_DIR/main.go"
  bats_git add main.go
  bats_git commit --quiet -m "add main.go"
  echo 'changed' >> "$BATS_GIT_DIR/main.go"

  is-go() { return 0; }
  go-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.go-lint-args"
    printf ''
  }
  bats_mock is-go go-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.go-lint-args"
}

# ─── SVG ─────────────────────────────────────────────────────────────────────

@test "exits 0 when is-svg true and svg-lint has no output" {
  echo '<svg></svg>' > "$BATS_GIT_DIR/icon.svg"
  bats_git add icon.svg
  bats_git commit --quiet -m "add icon.svg"
  echo 'changed' >> "$BATS_GIT_DIR/icon.svg"

  is-svg() { return 0; }
  svg-lint() { printf ''; }
  bats_mock is-svg svg-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows SVG header and errors when is-svg true and svg-lint has output" {
  echo '<svg></svg>' > "$BATS_GIT_DIR/icon.svg"
  bats_git add icon.svg
  bats_git commit --quiet -m "add icon.svg"
  echo 'changed' >> "$BATS_GIT_DIR/icon.svg"

  is-svg() { return 0; }
  svg-lint() {
    printf 'icon.svg:1: parser error : Extra content at the end of the document\n'
    return 1
  }
  bats_mock is-svg svg-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── SVG ──" ]]
  [[ "$output" =~ icon.svg ]]
}

@test "exits 0 when is-svg is false for all dirty files" {
  echo '<svg></svg>' > "$BATS_GIT_DIR/icon.svg"
  bats_git add icon.svg
  bats_git commit --quiet -m "add icon.svg"
  echo 'changed' >> "$BATS_GIT_DIR/icon.svg"

  is-svg() { return 1; }
  bats_mock is-svg

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "calls svg-lint with --fix flag when dirty svg files are found" {
  echo '<svg></svg>' > "$BATS_GIT_DIR/icon.svg"
  bats_git add icon.svg
  bats_git commit --quiet -m "add icon.svg"
  echo 'changed' >> "$BATS_GIT_DIR/icon.svg"

  is-svg() { return 0; }
  svg-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.svg-lint-args"
    printf ''
  }
  bats_mock is-svg svg-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.svg-lint-args"
}

# ─── MARKDOWN ─────────────────────────────────────────────────────────────────

@test "exits 0 when is-markdown true and markdown-lint has no output" {
  echo '# Title' > "$BATS_GIT_DIR/README.md"
  bats_git add README.md
  bats_git commit --quiet -m "add README.md"
  echo 'changed' >> "$BATS_GIT_DIR/README.md"

  is-markdown() { return 0; }
  markdown-lint() { printf ''; }
  bats_mock is-markdown markdown-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows Markdown header and errors when is-markdown true and markdown-lint has output" {
  echo '# Title' > "$BATS_GIT_DIR/README.md"
  bats_git add README.md
  bats_git commit --quiet -m "add README.md"
  echo 'changed' >> "$BATS_GIT_DIR/README.md"

  is-markdown() { return 0; }
  markdown-lint() {
    printf 'README.md\n  3:1  error  Multiple top-level headings  MD025\n'
    return 1
  }
  bats_mock is-markdown markdown-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── Markdown ──" ]]
  [[ "$output" == *"3:1  error  Multiple top-level headings  MD025"* ]]
}

@test "exits 0 when is-markdown is false for all dirty files" {
  echo '# Title' > "$BATS_GIT_DIR/README.md"
  bats_git add README.md
  bats_git commit --quiet -m "add README.md"
  echo 'changed' >> "$BATS_GIT_DIR/README.md"

  is-markdown() { return 1; }
  bats_mock is-markdown

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "calls markdown-lint with --fix flag when dirty markdown files are found" {
  echo '# Title' > "$BATS_GIT_DIR/README.md"
  bats_git add README.md
  bats_git commit --quiet -m "add README.md"
  echo 'changed' >> "$BATS_GIT_DIR/README.md"

  is-markdown() { return 0; }
  markdown-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.markdown-lint-args"
    printf ''
  }
  bats_mock is-markdown markdown-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.markdown-lint-args"
}

@test "formats a dirty markdown file in place with the real markdown-lint" {
  printf '# Title\n' > "$BATS_GIT_DIR/README.md"
  bats_git add README.md
  bats_git commit --quiet -m "add README.md"
  printf '# Title\n\n*   item one\n*   item two\n' > "$BATS_GIT_DIR/README.md"

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
  [[ "$(< "$BATS_GIT_DIR/README.md")" == *"- item one"* ]]
}

# ─── LUA ──────────────────────────────────────────────────────────────────────

@test "exits 0 when is-lua true and lua-lint has no output" {
  echo 'local x = 1' > "$BATS_GIT_DIR/script.lua"
  bats_git add script.lua
  bats_git commit --quiet -m "add script.lua"
  echo 'changed' >> "$BATS_GIT_DIR/script.lua"

  is-lua() { return 0; }
  lua-lint() { printf ''; }
  bats_mock is-lua lua-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows Lua header and errors when is-lua true and lua-lint has output" {
  echo 'local x = 1' > "$BATS_GIT_DIR/script.lua"
  bats_git add script.lua
  bats_git commit --quiet -m "add script.lua"
  echo 'changed' >> "$BATS_GIT_DIR/script.lua"

  is-lua() { return 0; }
  lua-lint() {
    printf 'script.lua
  1:7  warn  x is unused  unused_variable
'
    return 1
  }
  bats_mock is-lua lua-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── Lua ──" ]]
  [[ "$output" == *"1:7  warn  x is unused  unused_variable"* ]]
}

@test "exits 0 when is-lua is false for all dirty files" {
  echo 'local x = 1' > "$BATS_GIT_DIR/script.lua"
  bats_git add script.lua
  bats_git commit --quiet -m "add script.lua"
  echo 'changed' >> "$BATS_GIT_DIR/script.lua"

  is-lua() { return 1; }
  bats_mock is-lua

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "calls lua-lint with --fix flag when dirty lua files are found" {
  echo 'local x = 1' > "$BATS_GIT_DIR/script.lua"
  bats_git add script.lua
  bats_git commit --quiet -m "add script.lua"
  echo 'changed' >> "$BATS_GIT_DIR/script.lua"

  is-lua() { return 0; }
  lua-lint() {
    printf '%s
' "$@" > "$BATS_TMP_DIR/.lua-lint-args"
    printf ''
  }
  bats_mock is-lua lua-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.lua-lint-args"
}

# ─── YML ──────────────────────────────────────────────────────────────────────

@test "calls yml-lint with --fix flag when dirty yml files are found" {
  echo 'key: value' > "$BATS_GIT_DIR/config.yml"
  bats_git add config.yml
  bats_git commit --quiet -m "add config.yml"
  echo 'other: value' >> "$BATS_GIT_DIR/config.yml"

  yml-lint() {
    printf '%s\n' "$@" > "$BATS_TMP_DIR/.yml-lint-args"
    printf ''
  }
  bats_mock yml-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  grep -q -- '--fix' "$BATS_TMP_DIR/.yml-lint-args"
  grep -q -- 'config.yml' "$BATS_TMP_DIR/.yml-lint-args"
}

@test "shows YML header and errors when yml-lint has output" {
  echo 'key: value' > "$BATS_GIT_DIR/config.yml"
  bats_git add config.yml
  bats_git commit --quiet -m "add config.yml"
  echo 'other: value' >> "$BATS_GIT_DIR/config.yml"

  yml-lint() {
    printf 'config.yml:2:1 error Missing space\n'
    return 1
  }
  bats_mock yml-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── YML ──" ]]
  [[ "$output" =~ config.yml ]]
}

@test "does not pass dirty yaml files to yml-lint" {
  echo 'key: value' > "$BATS_GIT_DIR/config.yaml"
  bats_git add config.yaml
  bats_git commit --quiet -m "add config.yaml"
  echo 'other: value' >> "$BATS_GIT_DIR/config.yaml"

  yml-lint() {
    printf 'called\n' > "$BATS_TMP_DIR/.yml-lint-called"
    printf ''
  }
  bats_mock yml-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ ! -e "$BATS_TMP_DIR/.yml-lint-called" ]]
}

@test "prints no YML section when no yml file is dirty" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"

  is-zsh() { return 0; }
  zsh-lint() { printf ''; }
  yml-lint() {
    printf 'unexpected\n'
    return 1
  }
  bats_mock is-zsh zsh-lint yml-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ ! "$output" =~ "YML" ]]
}

# ─── LINTER FAILURE ───────────────────────────────────────────────────────────

@test "exits 0 when a linter prints output but exits 0" {
  echo '{}' > "$BATS_GIT_DIR/data.json"
  bats_git add data.json
  bats_git commit --quiet -m "add data.json"
  echo 'changed' >> "$BATS_GIT_DIR/data.json"

  is-json() { return 0; }
  json-lint() { printf 'Fixed 1 file\n'; }
  bats_mock is-json json-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

@test "shows JSON header and failure when json-lint exits 1 with empty output" {
  echo '{}' > "$BATS_GIT_DIR/data.json"
  bats_git add data.json
  bats_git commit --quiet -m "add data.json"
  echo 'changed' >> "$BATS_GIT_DIR/data.json"

  is-json() { return 0; }
  json-lint() { return 1; }
  bats_mock is-json json-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── JSON ──" ]]
  [[ "$output" == *"linter failed (exit 1)"* ]]
  [[ ! "$output" =~ "All files are clean" ]]
}

@test "shows the real exit code when a text linter fails with empty output" {
  echo '{}' > "$BATS_GIT_DIR/data.json"
  bats_git add data.json
  bats_git commit --quiet -m "add data.json"
  echo 'changed' >> "$BATS_GIT_DIR/data.json"

  is-json() { return 0; }
  json-lint() { return 2; }
  bats_mock is-json json-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"linter failed (exit 2)"* ]]
}

@test "shows ZSH header and failure when zsh-lint exits 1 with empty output" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  bats_git add script.zsh
  bats_git commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"

  is-zsh() { return 0; }
  zsh-lint() { return 1; }
  bats_mock is-zsh zsh-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── ZSH ──" ]]
  [[ "$output" == *"linter failed (exit 1)"* ]]
}

@test "shows only violations when a text linter exits 1 with violations" {
  echo '{}' > "$BATS_GIT_DIR/data.json"
  bats_git add data.json
  bats_git commit --quiet -m "add data.json"
  echo 'changed' >> "$BATS_GIT_DIR/data.json"

  is-json() { return 0; }
  json-lint() {
    printf 'data.json:1:1: invalid JSON\n'
    return 1
  }
  bats_mock is-json json-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── JSON ──" ]]
  [[ "$output" == *"data.json:1:1: invalid JSON"* ]]
  [[ ! "$output" =~ "linter failed" ]]
}

# ─── ALL ──────────────────────────────────────────────────────────────────────

@test "shows both headers when both zsh and bats have errors" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  echo 'content' > "$BATS_GIT_DIR/test.bats"
  bats_git add script.zsh test.bats
  bats_git commit --quiet -m "add files"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/test.bats"

  is-zsh() { [[ "$1" == *.zsh ]]; }
  is-bats() { [[ "$1" == *.bats ]]; }
  zsh-lint() {
    printf 'script.zsh\n  1:1  error  group locals  noGroupedLocals\n'
    return 1
  }
  bats-lint() {
    printf 'test.bats\n  1:1  error  use bats_run_zsh  noRunZsh\n'
    return 1
  }
  bats_mock is-zsh is-bats zsh-lint bats-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 1 ]]
  [[ "$output" =~ "── ZSH ──" ]]
  [[ "$output" =~ "── BATS ──" ]]
  [[ ! "$output" =~ "All files are clean" ]]
}

@test "exits 0 when both zsh and bats have no errors" {
  echo 'content' > "$BATS_GIT_DIR/script.zsh"
  echo 'content' > "$BATS_GIT_DIR/test.bats"
  bats_git add script.zsh test.bats
  bats_git commit --quiet -m "add files"
  echo 'changed' >> "$BATS_GIT_DIR/script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/test.bats"

  is-zsh() { [[ "$1" == *.zsh ]]; }
  is-bats() { [[ "$1" == *.bats ]]; }
  zsh-lint() { printf ''; }
  bats-lint() { printf ''; }
  bats_mock is-zsh is-bats zsh-lint bats-lint

  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$output" = "✔ All files are clean" ]]
}

# ─── SUBMODULES ──────────────────────────────────────────────────────────────

@test "lints dirty submodule ZSH files" {
  bats_git_submodule "$BATS_GIT_DIR" my-sub
  echo 'content' > "$BATS_GIT_DIR/my-sub/script.zsh"
  git -C "$BATS_GIT_DIR/my-sub" add script.zsh
  git -C "$BATS_GIT_DIR/my-sub" commit --quiet -m "add script.zsh"
  echo 'changed' >> "$BATS_GIT_DIR/my-sub/script.zsh"

  zsh-lint() { echo "$@" > "$BATS_TMP_DIR/zsh-lint-calls.txt"; }
  bats_mock zsh-lint

  bats_disable_worktree_aware
  bats_run_zsh "cd $BATS_GIT_DIR && git-file-lint"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$BATS_TMP_DIR/zsh-lint-calls.txt")" = "--fix $BATS_GIT_DIR/my-sub/script.zsh" ]]
}
