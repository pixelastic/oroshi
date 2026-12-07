bats_load_library 'helper'

setup() {
  bats_tmp_dir

  # Archives fixture: <date>_<time>_<project>--<slug> folders
  mkdir -p \
    "$BATS_TMP_DIR/archives/2026-08-25_17-00_oroshi--alpha" \
    "$BATS_TMP_DIR/archives/2026-08-26_11-24_aberlaas--beta" \
    "$BATS_TMP_DIR/archives/2026-08-27_09-10_oroshi--gamma"
  bats_mock_env "OROSHI_WORKTREE_ARCHIVES_DIR" "$BATS_TMP_DIR/archives"
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR/state"
  REGISTRY="$BATS_TMP_DIR/state/claude/blog-topic/topics.json"
}

@test "chosen: records the slug with its project, date and archive path" {
  bats_run_zsh "blog-topic-end --chosen alpha"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.chosen' "$REGISTRY")" == "{\"alpha\":{\"project\":\"oroshi\",\"date\":\"2026-08-25\",\"archive\":\"$BATS_TMP_DIR/archives/2026-08-25_17-00_oroshi--alpha\"}}" ]]
  [[ "$(jq --compact-output '.ignored' "$REGISTRY")" == "{}" ]]
}

@test "chosen: rejects a second --chosen and writes nothing" {
  bats_run_zsh "blog-topic-end --chosen alpha --chosen gamma"
  [[ "$status" -eq 1 ]]
  [[ ! -e "$REGISTRY" ]]
}

@test "ignored: records one slug with its project and date" {
  bats_run_zsh "blog-topic-end --ignored beta"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.ignored' "$REGISTRY")" == '{"beta":{"project":"aberlaas","date":"2026-08-26"}}' ]]
  [[ "$(jq --compact-output '.chosen' "$REGISTRY")" == "{}" ]]
}

@test "ignored: records several slugs in one call" {
  bats_run_zsh "blog-topic-end --ignored beta --ignored gamma"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.ignored' "$REGISTRY")" == '{"beta":{"project":"aberlaas","date":"2026-08-26"},"gamma":{"project":"oroshi","date":"2026-08-27"}}' ]]
}

@test "chosen and ignored: records both in one call" {
  bats_run_zsh "blog-topic-end --chosen alpha --ignored beta --ignored gamma"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.chosen | keys' "$REGISTRY")" == '["alpha"]' ]]
  [[ "$(jq --compact-output '.ignored | keys' "$REGISTRY")" == '["beta","gamma"]' ]]
}

@test "registry: creates the file and its folder when missing" {
  [[ ! -d "$BATS_TMP_DIR/state" ]]
  bats_run_zsh "blog-topic-end --ignored beta"
  [[ -f "$REGISTRY" ]]
}

@test "registry: keeps the entries already in it" {
  mkdir -p "$(dirname "$REGISTRY")"
  jo \
    chosen="$(jo -- 'old-chosen='"$(jo project=oroshi date=2026-01-01 archive=/old)")" \
    ignored="$(jo -- 'old-ignored='"$(jo project=oroshi date=2026-01-02)")" \
    > "$REGISTRY"

  bats_run_zsh "blog-topic-end --chosen alpha --ignored beta"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.chosen | keys' "$REGISTRY")" == '["alpha","old-chosen"]' ]]
  [[ "$(jq --compact-output '.ignored | keys' "$REGISTRY")" == '["beta","old-ignored"]' ]]
  [[ "$(jq --raw-output '.chosen["old-chosen"].archive' "$REGISTRY")" == "/old" ]]
}

@test "registry: running the same call twice leaves it unchanged" {
  bats_run_zsh "blog-topic-end --chosen alpha --ignored beta"
  local first="$(cat "$REGISTRY")"
  bats_run_zsh "blog-topic-end --chosen alpha --ignored beta"
  [[ "$status" -eq 0 ]]
  [[ "$(cat "$REGISTRY")" == "$first" ]]
}

@test "errors: an unknown slug exits 1 and writes nothing" {
  bats_run_zsh "blog-topic-end --chosen alpha --ignored nope"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"nope"* ]]
  [[ ! -e "$REGISTRY" ]]
}

@test "errors: a slug both chosen and ignored exits 1 and writes nothing" {
  bats_run_zsh "blog-topic-end --chosen alpha --ignored alpha"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"alpha"* ]]
  [[ ! -e "$REGISTRY" ]]
}

@test "errors: a failing call leaves an existing registry untouched" {
  bats_run_zsh "blog-topic-end --ignored beta"
  local before="$(cat "$REGISTRY")"
  bats_run_zsh "blog-topic-end --ignored gamma --ignored nope"
  [[ "$status" -eq 1 ]]
  [[ "$(cat "$REGISTRY")" == "$before" ]]
}

@test "archives: uses the oldest folder when a slug has several" {
  mkdir -p \
    "$BATS_TMP_DIR/archives/2026-09-01_08-00_oroshi--alpha" \
    "$BATS_TMP_DIR/archives/2026-07-01_08-00_aberlaas--alpha"
  bats_run_zsh "blog-topic-end --chosen alpha"
  [[ "$(jq --raw-output '.chosen.alpha.project' "$REGISTRY")" == "aberlaas" ]]
  [[ "$(jq --raw-output '.chosen.alpha.date' "$REGISTRY")" == "2026-07-01" ]]
  [[ "$(jq --raw-output '.chosen.alpha.archive' "$REGISTRY")" == "$BATS_TMP_DIR/archives/2026-07-01_08-00_aberlaas--alpha" ]]
}

@test "archives: does not match a slug that only ends like the wanted one" {
  mkdir -p "$BATS_TMP_DIR/archives/2026-06-01_08-00_oroshi--big-alpha"
  bats_run_zsh "blog-topic-end --ignored big-alpha"
  [[ "$(jq --raw-output '.ignored["big-alpha"].date' "$REGISTRY")" == "2026-06-01" ]]
  bats_run_zsh "blog-topic-end --ignored lpha"
  [[ "$status" -eq 1 ]]
}
