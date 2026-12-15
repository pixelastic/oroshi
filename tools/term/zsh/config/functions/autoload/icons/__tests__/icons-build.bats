bats_load_library 'helper'

setup() {
  bats_tmp_dir

  THEMING_DIR="$BATS_TMP_DIR/tools/term/zsh/config/theming"
  mkdir -p "$THEMING_DIR/src"
  mkdir -p "$THEMING_DIR/dist"

  bats_mock_env "OROSHI_ROOT" "$BATS_TMP_DIR"

  cat >"$THEMING_DIR/src/icons.jsonc" <<'JSONC'
{
  "badge": "★",
  "git": {
    "branch": ""
  }
}
JSONC
}

# --- ZSH output ---

@test "produces dist/icons.zsh with typeset declaration" {
  bats_run_zsh "icons-build"
  [[ "$status" -eq 0 ]]
  [[ -f "$THEMING_DIR/dist/icons.zsh" ]]
  run grep "typeset -gA ICONS" "$THEMING_DIR/dist/icons.zsh"
  [[ "$status" -eq 0 ]]
}

@test "flat key appears as ICONS[badge]=\"glyph\" line in dist/icons.zsh" {
  bats_run_zsh "icons-build"
  run grep 'ICONS\[badge\]="★"' "$THEMING_DIR/dist/icons.zsh"
  [[ "$status" -eq 0 ]]
}

@test "flat key value is accessible after sourcing dist/icons.zsh" {
  bats_run_zsh "icons-build"
  bats_run_zsh "source '${THEMING_DIR}/dist/icons.zsh' && echo \${ICONS[badge]}"
  [[ "${lines[0]}" = "★" ]]
}

@test "nested key git.branch flattens to ICONS[git-branch] in dist/icons.zsh" {
  bats_run_zsh "icons-build"
  bats_run_zsh "source '${THEMING_DIR}/dist/icons.zsh' && echo \${ICONS[git-branch]}"
  [[ "${lines[0]}" = "" ]]
}

# --- JSON output ---

@test "produces dist/icons.json" {
  bats_run_zsh "icons-build"
  [[ -f "$THEMING_DIR/dist/icons.json" ]]
}

@test "dist/icons.json has correct glyph for badge key" {
  bats_run_zsh "icons-build"
  run jq -r '.badge' "$THEMING_DIR/dist/icons.json"
  [[ "$output" = "★" ]]
}

# --- End-to-end through icons-load-definitions ---

@test "after icons-build then icons-load-definitions, badge key is accessible" {
  bats_run_zsh "icons-build && icons-load-definitions && echo \${ICONS[badge]}"
  [[ "${lines[0]}" = "★" ]]
}

# --- Both outputs ---

@test "generates both dist/icons.zsh and dist/icons.json in a single run" {
  bats_run_zsh "icons-build"
  [[ "$status" -eq 0 ]]
  [[ -f "$THEMING_DIR/dist/icons.zsh" ]]
  [[ -f "$THEMING_DIR/dist/icons.json" ]]
}

# --- Default key ---

@test "an object with a default key does not export an alias on the object name" {
  cat >"$THEMING_DIR/src/icons.jsonc" <<'JSONC'
{
  "git": {
    "pullrequest": {
      "default": "A",
      "open": "B"
    }
  }
}
JSONC
  bats_run_zsh "icons-build"
  bats_run_zsh "source '${THEMING_DIR}/dist/icons.zsh' && echo \"[\${ICONS[git-pullrequest]}] \${ICONS[git-pullrequest-default]} \${ICONS[git-pullrequest-open]}\""
  [[ "${lines[0]}" = "[] A B" ]]
  run jq --raw-output '.git.pullrequest | type' "$THEMING_DIR/dist/icons.json"
  [[ "$output" = "object" ]]
}

# --- Nested JSON ---

@test "dist/icons.json mirrors the nesting of the source" {
  cat >"$THEMING_DIR/src/icons.jsonc" <<'JSONC'
{
  "claude": {
    "default": "A",
    "mcp": {
      "algolia-docsearch": "B"
    }
  }
}
JSONC
  bats_run_zsh "icons-build"
  run jq --raw-output '.claude.default, .claude.mcp["algolia-docsearch"]' "$THEMING_DIR/dist/icons.json"
  [[ "${lines[0]}" = "A" ]]
  [[ "${lines[1]}" = "B" ]]
}

@test "dist/icons.json has no flat dashed key" {
  bats_run_zsh "icons-build"
  run jq --raw-output 'keys | join(",")' "$THEMING_DIR/dist/icons.json"
  [[ "$output" = "badge,git" ]]
}

@test "dist/icons.zsh joins nested keys with dashes" {
  cat >"$THEMING_DIR/src/icons.jsonc" <<'JSONC'
{
  "claude": {
    "default": "A",
    "mcp": {
      "algolia-docsearch": "B"
    }
  }
}
JSONC
  bats_run_zsh "icons-build"
  bats_run_zsh "source '${THEMING_DIR}/dist/icons.zsh' && echo \${ICONS[claude-default]} \${ICONS[claude-mcp-algolia-docsearch]}"
  [[ "${lines[0]}" = "A B" ]]
}
