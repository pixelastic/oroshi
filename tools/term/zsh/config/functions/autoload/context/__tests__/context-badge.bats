bats_load_library 'helper'

setup() {
  bats_tmp_dir

  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[git-worktree]=42
    COLORS[git-worktree-foreground]=99
    COLORS[claude-spinoff-tangent-badge]=226
    COLORS[claude-spinoff-tangent-badge-foreground]=16
    COLORS[claude-spinoff-worker-badge]=34
    COLORS[claude-spinoff-worker-badge-foreground]=15
  }
  # Default: simple project, no worktree branch
  context-raw() { REPLY="my-project▮▮/repos/my-project"; }
  projects-load-definitions() {
    typeset -gA PROJECTS
    PROJECTS[my-project:background:ansi]=77
    PROJECTS[my-project:foreground:ansi]=11
    PROJECTS[my-project:icon]="x "
    PROJECTS[my-project:hideNameInPrompt]=0
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[badge-separator]="S"
    ICONS[claude-spinoff-worker]="W "
  }
  bats_mock colors-load-definitions context-raw projects-load-definitions icons-load-definitions
}

# --- Simple project ---

@test "simple project: output contains name" {
  bats_run_zsh "context-badge /some/path"
  local actual="$(bats_strip_ansi "$output")"
  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S" ]]
}

@test "simple project: output has ANSI sequences" {
  bats_run_zsh "context-badge /some/path"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *$'\e['* ]]
}

@test "simple project: --zsh flag outputs zsh codes not ANSI" {
  bats_run_zsh "context-badge /some/path --zsh"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"%K{"* ]]
  [[ "$output" != *$'\e['* ]]
}

# --- Worktree ---

@test "worktree: output contains project name and branch" {
  context-raw() { REPLY="my-project▮fix/bug▮/worktrees/my-project--fix_bug"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /some/path"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S fix/bug S" ]]
}

# --- Submodule-in-worktree ---

@test "submodule-in-worktree: badge contains superproject worktree branch" {
  context-raw() { REPLY="my-project▮feat/x▮/worktrees/my-project--feat_x"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /some/submodule/path"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S feat/x S" ]]
}

# --- hideNameInPrompt ---

@test "hideNameInPrompt: project name absent from output" {
  projects-load-definitions() {
    typeset -gA PROJECTS
    PROJECTS[my-project:background:ansi]=77
    PROJECTS[my-project:foreground:ansi]=11
    PROJECTS[my-project:icon]=x
    PROJECTS[my-project:hideNameInPrompt]=1
  }
  bats_mock projects-load-definitions

  bats_run_zsh "context-badge /some/path"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x S" ]]
}

# --- No project ---

@test "no project: empty output" {
  context-raw() { REPLY="▮▮"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /tmp/random"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

# --- Tangent ---

@test "tangent: project and tangent badges when no worktree" {
  bats_run_zsh "context-badge /some/path --tangent my-tangent"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S my-tangent S" ]]
}

@test "tangent: project, worktree and tangent badges inside a worktree" {
  context-raw() { REPLY="my-project▮fix/bug▮/worktrees/my-project--fix_bug"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /some/path --tangent my-tangent"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S fix/bug S my-tangent S" ]]
}

@test "tangent: badge uses the tangent background" {
  bats_run_zsh "context-badge /some/path --tangent my-tangent"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"48;5;226"* ]]
}

@test "tangent: output without the flag is unchanged" {
  bats_run_zsh "context-badge /some/path"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S" ]]
  [[ "$output" != *"48;5;226"* ]]
}

@test "tangent: works with the --zsh flag" {
  bats_run_zsh "context-badge /some/path --zsh --tangent my-tangent"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"%K{226}"* ]]
  [[ "$output" == *"my-tangent"* ]]
  [[ "$output" != *$'\e['* ]]
}

@test "tangent: empty output when no project, even with the flag" {
  context-raw() { REPLY="▮▮"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /tmp/random --tangent my-tangent"

  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

# --- Worker ---

@test "worker: worker badge after the worktree badge" {
  context-raw() { REPLY="my-project▮fix/bug▮/worktrees/my-project--fix_bug"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /some/path --worker my-worker"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S fix/bug S W my-worker S" ]]
}

@test "worker: worker badge after the project badge when no worktree" {
  bats_run_zsh "context-badge /some/path --worker my-worker"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S W my-worker S" ]]
}

@test "worker: badge uses the worker background" {
  bats_run_zsh "context-badge /some/path --worker my-worker"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"48;5;34"* ]]
}

@test "worker: output without the flag is unchanged" {
  bats_run_zsh "context-badge /some/path"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " x my-project S" ]]
  [[ "$output" != *"48;5;34"* ]]
}

@test "worker: empty output when no project, even with the flag" {
  context-raw() { REPLY="▮▮"; }
  bats_mock context-raw

  bats_run_zsh "context-badge /tmp/random --worker my-worker"

  [[ "$status" -eq 0 ]]
  [[ "$output" == "" ]]
}

# --- Sudo ---

@test "sudo: sudo badge comes first, before the project badge" {
  colors-load-definitions() {
    typeset -gA COLORS
    COLORS[claude-sudo-badge]=196
    COLORS[claude-sudo-badge-foreground]=250
  }
  icons-load-definitions() {
    typeset -gA ICONS
    ICONS[badge-separator]="S"
    ICONS[claude-sudo]="U "
  }
  bats_mock colors-load-definitions icons-load-definitions

  bats_run_zsh "context-badge /some/path --sudo"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$status" -eq 0 ]]
  [[ "$actual" == " U S x my-project S" ]]
  [[ "$output" == *"48;5;196"* ]]
}

@test "sudo: output without the flag has no sudo badge" {
  bats_run_zsh "context-badge /some/path"
  local actual="$(bats_strip_ansi "$output")"

  [[ "$actual" == " x my-project S" ]]
}
