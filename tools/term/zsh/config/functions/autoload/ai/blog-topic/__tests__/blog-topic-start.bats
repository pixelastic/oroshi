bats_load_library 'helper'

setup() {
  bats_tmp_dir

  mkdir -p "$BATS_TMP_DIR/archives"
  bats_mock_env "OROSHI_WORKTREE_ARCHIVES_DIR" "$BATS_TMP_DIR/archives"
  bats_mock_env "OROSHI_FOLDER_STATE" "$BATS_TMP_DIR/state"
  REGISTRY="$BATS_TMP_DIR/state/claude/blog-topic/topics.json"
}

# Create archive folders from <date>_<time>_<project>--<slug> names
makeArchives() {
  local name=""
  for name in "$@"; do
    mkdir -p "$BATS_TMP_DIR/archives/$name"
  done
}

# Write a registry with the given chosen and ignored slugs
makeRegistry() {
  local chosen="$1"
  local ignored="$2"
  mkdir -p "$(dirname "$REGISTRY")"
  jq --null-input \
    --arg chosen "$chosen" \
    --arg ignored "$ignored" \
    '{
      chosen: ($chosen | split(" ") | map(select(. != "") | {key: ., value: {}}) | from_entries),
      ignored: ($ignored | split(" ") | map(select(. != "") | {key: ., value: {}}) | from_entries)
    }' > "$REGISTRY"
}

@test "listing: prints the oldest topics first" {
  makeArchives \
    "2026-08-27_09-10_oroshi--gamma" \
    "2026-08-25_17-00_oroshi--alpha" \
    "2026-08-26_11-24_aberlaas--beta"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["alpha","beta","gamma"]' ]]
}

@test "listing: prints five topics at most" {
  makeArchives \
    "2026-08-01_10-00_oroshi--one" \
    "2026-08-02_10-00_oroshi--two" \
    "2026-08-03_10-00_oroshi--three" \
    "2026-08-04_10-00_oroshi--four" \
    "2026-08-05_10-00_oroshi--five" \
    "2026-08-06_10-00_oroshi--six" \
    "2026-08-07_10-00_oroshi--seven"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["one","two","three","four","five"]' ]]
}

@test "listing: prints fewer when fewer remain" {
  makeArchives \
    "2026-08-01_10-00_oroshi--one" \
    "2026-08-02_10-00_oroshi--two"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq 'length' <<<"$output")" == "2" ]]
}

@test "listing: prints an empty array when none remain" {
  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.' <<<"$output")" == "[]" ]]
}

@test "listing: keeps only the oldest archive of a repeated slug" {
  makeArchives \
    "2026-09-10_10-00_aberlaas--alpha" \
    "2026-08-25_17-00_oroshi--alpha" \
    "2026-08-26_11-24_oroshi--beta"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["alpha","beta"]' ]]
  [[ "$(jq --raw-output '.[0].project' <<<"$output")" == "oroshi" ]]
  [[ "$(jq --raw-output '.[0].date' <<<"$output")" == "2026-08-25" ]]
}

@test "listing: counts a slug reused by one project once" {
  makeArchives \
    "2026-08-25_17-00_oroshi--alpha" \
    "2026-09-01_08-00_oroshi--alpha"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq 'length' <<<"$output")" == "1" ]]
}

@test "listing: does not filter small archives out" {
  makeArchives "2026-08-25_17-00_oroshi--tiny"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["tiny"]' ]]
}

@test "registry: skips chosen slugs" {
  makeArchives \
    "2026-08-25_17-00_oroshi--alpha" \
    "2026-08-26_11-24_oroshi--beta"
  makeRegistry "alpha" ""

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["beta"]' ]]
}

@test "registry: skips ignored slugs" {
  makeArchives \
    "2026-08-25_17-00_oroshi--alpha" \
    "2026-08-26_11-24_oroshi--beta"
  makeRegistry "" "beta"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["alpha"]' ]]
}

@test "registry: skips chosen and ignored slugs before taking five" {
  makeArchives \
    "2026-08-01_10-00_oroshi--one" \
    "2026-08-02_10-00_oroshi--two" \
    "2026-08-03_10-00_oroshi--three" \
    "2026-08-04_10-00_oroshi--four" \
    "2026-08-05_10-00_oroshi--five" \
    "2026-08-06_10-00_oroshi--six" \
    "2026-08-07_10-00_oroshi--seven"
  makeRegistry "one" "two"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["three","four","five","six","seven"]' ]]
}

@test "registry: works when the registry file is missing" {
  makeArchives "2026-08-25_17-00_oroshi--alpha"
  [[ ! -e "$REGISTRY" ]]

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output 'map(.slug)' <<<"$output")" == '["alpha"]' ]]
}

@test "output: each entry carries slug, project, date and archive path" {
  makeArchives "2026-08-26_11-24_aberlaas--beta"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.' <<<"$output")" == "[{\"slug\":\"beta\",\"project\":\"aberlaas\",\"date\":\"2026-08-26\",\"archive\":\"$BATS_TMP_DIR/archives/2026-08-26_11-24_aberlaas--beta\"}]" ]]
}

@test "output: keeps a numeric slug a string" {
  makeArchives "2026-08-26_11-24_oroshi--2026"

  bats_run_zsh "blog-topic-start"
  [[ "$status" -eq 0 ]]
  [[ "$(jq --compact-output '.[0].slug' <<<"$output")" == '"2026"' ]]
}
