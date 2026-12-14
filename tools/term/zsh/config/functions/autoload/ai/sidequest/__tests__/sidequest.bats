bats_load_library 'helper'

setup() {
  bats_tmp_dir
  mkdir -p "$BATS_TMP_DIR/repo"

  # OROSHI_ROOT points to a sandbox holding the projects registry and the instructions file
  local registryDir="$BATS_TMP_DIR/root/tools/term/zsh/config/theming/dist"
  local skillDir="$BATS_TMP_DIR/root/tools/ai/claude/config/skills/sidequest/references"
  mkdir -p "$registryDir" "$skillDir"
  {
    printf 'typeset -gA PROJECTS\n'
    printf 'PROJECTS[oroshi:path]="/home/tim/local/dev/oroshi"\n'
    printf 'PROJECTS[myproject:path]="/home/tim/local/dev/myproject"\n'
  } > "$registryDir/projects.zsh"
  printf '## Agent Instructions\n\n1. Read this document\n' > "$skillDir/template.md"
  bats_mock_env "OROSHI_ROOT" "$BATS_TMP_DIR/root"
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR/state"
}

# Mock every command that touches git or Kitty
mockLauncher() {
  project-path() { echo "$BATS_TMP_DIR/repo"; }
  git-directory-is-repository() { return 0; }
  git-worktree-create() {
    echo "WORKTREE:$PWD:$*" >> "$BATS_TMP_DIR/calls"
    echo "yarn install noise"
  }
  git-worktree-path() { echo "$BATS_TMP_DIR/repo--$1"; }
  kitty-tab-create() { echo "TAB:$*" >> "$BATS_TMP_DIR/calls"; }
  bats_mock project-path git-directory-is-repository git-worktree-create git-worktree-path kitty-tab-create
}

@test "no slug: exits with error" {
  mockLauncher
  bats_run_zsh "sidequest --project oroshi <<<'context'"
  [[ "$status" -ne 0 ]]
}

@test "unknown project: prints candidates, exits 1 and creates nothing" {
  project-path() { return 1; }
  bats_mock project-path

  bats_run_zsh "sidequest my-slug --project nope <<<'context'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *'"status":"unknown"'* ]]
  [[ "$output" == *"oroshi▮"* ]]
  [[ "$output" == *"myproject▮"* ]]
  [[ ! -e "$BATS_TMP_DIR/state/claude/sidequests/my-slug.md" ]]
  [[ ! -e "$BATS_TMP_DIR/calls" ]]
}

@test "no --project, CWD is not a known project: prints candidates and exits 1" {
  project-name() { echo ""; }
  bats_mock project-name

  bats_run_zsh "sidequest my-slug <<<'context'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *'"status":"unknown"'* ]]
}

@test "no --project: uses the project of the CWD" {
  mockLauncher
  project-name() { echo "oroshi"; }
  bats_mock project-name

  bats_run_zsh "sidequest my-slug <<<'context'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == 'Sidequest created in tab `my-slug`' ]]
}

@test "empty stdin: exits with error and creates nothing" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi <<<''"
  [[ "$status" -ne 0 ]]
  [[ ! -e "$BATS_TMP_DIR/state/claude/sidequests/my-slug.md" ]]
}

@test "writes the document: title, verbatim instructions, then the context" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi <<<'the problem'"
  [[ "$status" -eq 0 ]]
  local expected=$'# Sidequest — my-slug\n\n## Agent Instructions\n\n1. Read this document\n\n---\n\n## Context\n\nthe problem'
  [[ "$(cat "$BATS_TMP_DIR/state/claude/sidequests/my-slug.md")" == "$expected" ]]
}

@test "--instructions: writes the given file verbatim instead of the default instructions" {
  mockLauncher
  printf '## Custom Instructions\n\n1. Do the custom thing\n' > "$BATS_TMP_DIR/custom.md"
  bats_run_zsh "sidequest my-slug --project oroshi --instructions $BATS_TMP_DIR/custom.md <<<'the problem'"
  [[ "$status" -eq 0 ]]
  local expected=$'# Sidequest — my-slug\n\n## Custom Instructions\n\n1. Do the custom thing\n\n---\n\n## Context\n\nthe problem'
  [[ "$(cat "$BATS_TMP_DIR/state/claude/sidequests/my-slug.md")" == "$expected" ]]
}

@test "--instructions: missing file exits 1 and creates nothing" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi --instructions $BATS_TMP_DIR/nope.md <<<'the problem'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"$BATS_TMP_DIR/nope.md"* ]]
  [[ ! -e "$BATS_TMP_DIR/state/claude/sidequests/my-slug.md" ]]
  [[ ! -e "$BATS_TMP_DIR/calls" ]]
}

@test "keeps special characters of the context untouched" {
  mockLauncher
  printf '%s\n' 'use `$HOME` and "quotes" and \n' > "$BATS_TMP_DIR/context.txt"
  bats_run_zsh "sidequest my-slug --project oroshi < $BATS_TMP_DIR/context.txt"
  [[ "$status" -eq 0 ]]
  [[ "$(tail -n 1 "$BATS_TMP_DIR/state/claude/sidequests/my-slug.md")" == 'use `$HOME` and "quotes" and \n' ]]
}

@test "creates the worktree from the project directory with the slug" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 0 ]]
  grep --fixed-strings --line-regexp "WORKTREE:$BATS_TMP_DIR/repo:my-slug" "$BATS_TMP_DIR/calls"
}

@test "opens the tab in the worktree with the document as prompt" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 0 ]]
  local tabCall="$(grep '^TAB:' "$BATS_TMP_DIR/calls")"
  [[ "$tabCall" == *"my-slug --cwd $BATS_TMP_DIR/repo--my-slug"* ]]
  [[ "$tabCall" == *"--cmd kitty-helper-claude-start @$BATS_TMP_DIR/state/claude/sidequests/my-slug.md"* ]]
  [[ "$tabCall" != *"--focus"* ]]
}

@test "--no-sandbox: passes the flag to claude in the tab command" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi --no-sandbox <<<'context'"
  [[ "$status" -eq 0 ]]
  local tabCall="$(grep '^TAB:' "$BATS_TMP_DIR/calls")"
  [[ "$tabCall" == *"--cmd kitty-helper-claude-start --no-sandbox @$BATS_TMP_DIR/state/claude/sidequests/my-slug.md"* ]]
}

@test "opens the tab with the sidequest variable set to project/slug" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 0 ]]
  local tabCall="$(grep '^TAB:' "$BATS_TMP_DIR/calls")"
  [[ "$tabCall" == *"--sidequest=oroshi/my-slug"* ]]
}

@test "success: prints one line and hides the install output" {
  mockLauncher
  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == 'Sidequest created in tab `my-slug`' ]]
  grep --quiet "yarn install noise" "$BATS_TMP_DIR/state/sidequest/my-slug.log"
}

@test "launch failure: exits 1 and prints the log path" {
  mockLauncher
  git-worktree-create() {
    echo "boom"
    return 1
  }
  bats_mock git-worktree-create

  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"$BATS_TMP_DIR/state/sidequest/my-slug.log"* ]]
  [[ "$output" != *"boom"* ]]
}

@test "project path is not a git repository: exits 1" {
  mockLauncher
  git-directory-is-repository() { return 1; }
  bats_mock git-directory-is-repository

  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$BATS_TMP_DIR/calls" ]]
}

@test "OS Window without focus: exits 0 and prints the success message" {
  mockLauncher
  jo -a "$(jo -p id=1 is_active=true is_focused=false windows="$(jo -a "$(jo id=5)")")" \
    | jq --compact-output '[{tabs: .}]' >"$BATS_TMP_DIR/ls.json"
  # Like Kitty, fail when a tab expression matches nothing
  kitty-remote() {
    [[ "$1" == "ls" ]] && { cat "$BATS_TMP_DIR/ls.json"; return 0; }
    echo "$*" >>"$BATS_TMP_DIR/kitty-calls"
    [[ "$*" == *"--match id:" ]] && return 1
    return 0
  }
  bats_mock kitty-remote
  bats_mock_env KITTY_WINDOW_ID 5
  bats_unmock kitty-tab-create

  bats_run_zsh "sidequest my-slug --project oroshi <<<'context'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == 'Sidequest created in tab `my-slug`' ]]
  run ! grep -q -- "--match id:$" "$BATS_TMP_DIR/kitty-calls"
}
