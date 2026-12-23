bats_load_library 'helper'

setup() {
	bats_tmp_dir
	cd "$BATS_TMP_DIR" || return 1

	# Trivial converter functions, sourced by each test command
	cat >"$BATS_TMP_DIR/converters.zsh" <<'CONVERTERS'
function txt-to-md() { cp "$1" "$2" }
# Talks on stdout, writes a partial output, then fails
function txt-to-html() {
  echo noise
  echo partial >"$2"
  false
}
function any-to-md() { cp "$1" "$2" }
# Writes the path it receives as its output
function txt-to-srt() { print -r -- "$2" >"$2" }
# Writes a partial output, fails, then runs a command that succeeds
function txt-to-log() {
  echo partial >"$2"
  false
  true
}
# Succeeds only on files holding "good"
function txt-to-csv() {
  echo partial >"$2"
  [[ "$(<$1)" == "good" ]]
}
# Succeeds without writing anything
function txt-to-json() { true }
# Receives an interruption in the middle of the conversion
# Ctrl-C signals both the shell and the converter subshell
function txt-to-xml() {
  zmodload zsh/system
  echo partial >"$2"
  kill -INT $$ $sysparams[pid]
  sleep 1
}
CONVERTERS

	echo "good" >a.txt
	echo "good" >b.txt
}

# Run convert-run after loading the trivial converters
# zsh starts inside the repository, so it loads the helpers of this worktree
run_convert() {
	cd "$BATS_TEST_DIRNAME" || return 1
	bats_run_zsh "cd $BATS_TMP_DIR; source converters.zsh; convert-run $*"
	cd "$BATS_TMP_DIR" || return 1
}

# No temporary file stays behind
expect_no_temp_file() {
	[[ -z "$(find "$BATS_TMP_DIR" -name "*tmp-*")" ]]
}

@test "converts every input next to its source" {
	run_convert "txt-to-md a.txt b.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a.md)" == "good" ]]
	[[ "$(cat b.md)" == "good" ]]
	expect_no_temp_file
}

@test "leaves the source unchanged" {
	run_convert "txt-to-md a.txt"
	[[ "$(cat a.txt)" == "good" ]]
}

@test "matches the source extension without case" {
	mv a.txt upper.TXT
	run_convert "txt-to-md upper.TXT"
	[[ "$status" -eq 0 ]]
	[[ -f upper.md ]]
}

@test "accepts any extension for an any-to function" {
	mv a.txt a.weird
	run_convert "any-to-md a.weird"
	[[ "$status" -eq 0 ]]
	[[ -f a.md ]]
}

@test "fails without input" {
	run_convert "txt-to-md"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"No input"* ]]
}

@test "converts nothing when one input is missing" {
	run_convert "txt-to-md a.txt missing.txt"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"missing.txt"* ]]
	[[ ! -e a.md ]]
}

@test "converts nothing when one input has the wrong extension" {
	echo "good" >c.log
	run_convert "txt-to-md a.txt c.log"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"c.log"* ]]
	[[ ! -e a.md ]]
}

@test "skips an existing output without failing" {
	echo "existing" >a.md
	run_convert "txt-to-md a.txt b.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a.md)" == "existing" ]]
	[[ -f b.md ]]
}

@test "--force overwrites an existing output" {
	echo "existing" >a.md
	run_convert "txt-to-md --force a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a.md)" == "good" ]]
}

@test "-f overwrites an existing output" {
	echo "existing" >a.md
	run_convert "txt-to-md -f a.txt"
	[[ "$(cat a.md)" == "good" ]]
}

@test "--force never overwrites the source" {
	mv a.txt a.md
	run_convert "any-to-md --force a.md"
	[[ "$status" -eq 1 ]]
	[[ "$(cat a.md)" == "good" ]]
}

@test "--output chooses the output path" {
	run_convert "txt-to-md --output other.md a.txt"
	[[ "$status" -eq 0 ]]
	[[ -f other.md ]]
	[[ ! -e a.md ]]
}

@test "--output refuses several inputs" {
	run_convert "txt-to-md --output other.md a.txt b.txt"
	[[ "$status" -eq 1 ]]
	[[ ! -e other.md ]]
}

@test "--output refuses another extension" {
	run_convert "txt-to-md --output other.log a.txt"
	[[ "$status" -eq 1 ]]
	[[ ! -e other.log ]]
}

@test "a failure removes the partial output and stops the batch" {
	echo "bad" >a.txt
	run_convert "txt-to-csv a.txt b.txt"
	[[ "$status" -eq 1 ]]
	[[ ! -e a.csv ]]
	[[ ! -e b.csv ]]
	expect_no_temp_file
}

@test "a failure in the middle of a converter is a failure" {
	run_convert "txt-to-log a.txt"
	[[ "$status" -eq 1 ]]
	[[ ! -e a.log ]]
	expect_no_temp_file
}

@test "a converter that writes nothing is a failure" {
	run_convert "txt-to-json a.txt"
	[[ "$status" -eq 1 ]]
	[[ ! -e a.json ]]
}

@test "an interruption leaves no temporary file" {
	run_convert "txt-to-xml a.txt"
	[[ "$status" -ne 0 ]]
	[[ ! -e a.xml ]]
	expect_no_temp_file
}

@test "a failure keeps the existing output under --force" {
	echo "bad" >a.txt
	echo "existing" >a.csv
	run_convert "txt-to-csv --force a.txt"
	[[ "$status" -eq 1 ]]
	[[ "$(cat a.csv)" == "existing" ]]
}

@test "a failure in the middle of a converter is caught when the caller handles errors" {
	run_convert "txt-to-log a.txt || echo caught"
	[[ "$output" == *"caught"* ]]
	[[ ! -e a.log ]]
}

@test "the converter writes next to the output, with the target extension" {
	mkdir out
	run_convert "txt-to-srt --output out/b.srt a.txt"
	local temporaryPath="$(cat out/b.srt)"
	[[ "$temporaryPath" != "$BATS_TMP_DIR/out/b.srt" ]]
	[[ "${temporaryPath%/*}" == "$BATS_TMP_DIR/out" ]]
	[[ "$temporaryPath" == *.srt ]]
}

@test "--stdout prints the result and writes no file" {
	run_convert "txt-to-md --stdout a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "good" ]]
	[[ ! -e a.md ]]
	expect_no_temp_file
}

@test "--stdout converts even when the output exists, and keeps it" {
	echo "existing" >a.md
	run_convert "txt-to-md --stdout a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$output" == "good" ]]
	[[ "$(cat a.md)" == "existing" ]]
}

@test "--stdout refuses a binary target" {
	run_convert "txt-to-mp4 --stdout a.txt"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"text output"* ]]
}

@test "--stdout refuses several inputs" {
	run_convert "txt-to-md --stdout a.txt b.txt"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"one input"* ]]
	[[ ! -e a.md ]]
}

@test "--stdout refuses --output" {
	run_convert "txt-to-md --stdout --output other.md a.txt"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--stdout"* ]]
	[[ ! -e other.md ]]
}

@test "--stdout prints nothing from a failed conversion" {
	echo "bad" >a.txt
	run_convert "txt-to-html --stdout a.txt 2>errors.log"
	[[ "$status" -eq 1 ]]
	[[ "$output" == "" ]]
	[[ "$(cat errors.log)" == *"Failed to convert"* ]]
}
