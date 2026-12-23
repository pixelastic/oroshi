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
# Writes one file per line of the input into the directory, in line order
# A "bad" line fails after the previous files were written
function txt-to-lst() {
  local line index=0
  echo extra >"$2/notes.xml"
  for line in "${(@f)"$(<$1)"}"; do
    [[ $line == "bad" ]] && return 1
    [[ $line == "" ]] && continue
    index=$((index + 1))
    echo "$line" >"$2/page-$index.lst"
  done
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

@test "--multiple writes a single output next to the source" {
	run_convert "--multiple txt-to-lst a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a.lst)" == "good" ]]
	[[ ! -e a ]]
	[[ ! -e notes.xml ]]
	expect_no_temp_file
}

@test "--multiple groups several outputs in a folder named after the source" {
	printf '%s\n' one two >a.txt
	run_convert "--multiple txt-to-lst a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a/a-01.lst)" == "one" ]]
	[[ "$(cat a/a-02.lst)" == "two" ]]
	[[ "$(find a -type f | wc -l)" -eq 2 ]]
	[[ ! -e a.lst ]]
	expect_no_temp_file
}

@test "--multiple numbers the outputs in numeric order" {
	seq 1 10 >a.txt
	run_convert "--multiple txt-to-lst a.txt"
	[[ "$(cat a/a-02.lst)" == "2" ]]
	[[ "$(cat a/a-10.lst)" == "10" ]]
}

@test "--multiple skips an input whose folder exists" {
	mkdir a
	run_convert "--multiple txt-to-lst a.txt b.txt"
	[[ "$status" -eq 0 ]]
	[[ "$output" == *"already exists"* ]]
	[[ ! -e a.lst ]]
	[[ -z "$(ls -A a)" ]]
	[[ -f b.lst ]]
}

@test "--multiple skips an input whose single output exists" {
	echo "existing" >a.lst
	printf '%s\n' one two >a.txt
	run_convert "--multiple txt-to-lst a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a.lst)" == "existing" ]]
	[[ ! -e a ]]
}

@test "--multiple --force removes only the old numbered outputs" {
	mkdir a
	touch a/a-01.lst a/a-07.lst a/a-cover.lst a/a-01.log a/keep.lst
	printf '%s\n' one two >a.txt
	run_convert "--multiple txt-to-lst --force a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a/a-01.lst)" == "one" ]]
	[[ ! -e a/a-07.lst ]]
	[[ -f a/a-cover.lst ]]
	[[ -f a/a-01.log ]]
	[[ -f a/keep.lst ]]
}

@test "--multiple --force removes old numbered outputs for a single output" {
	mkdir a
	touch a/a-01.lst a/keep.lst
	run_convert "--multiple txt-to-lst --force a.txt"
	[[ "$status" -eq 0 ]]
	[[ "$(cat a.lst)" == "good" ]]
	[[ ! -e a/a-01.lst ]]
	[[ -f a/keep.lst ]]
}

@test "--multiple changes nothing when the conversion fails" {
	mkdir a
	echo "old" >a/a-01.lst
	printf '%s\n' one bad >a.txt
	run_convert "--multiple txt-to-lst --force a.txt b.txt"
	[[ "$status" -eq 1 ]]
	[[ "$(cat a/a-01.lst)" == "old" ]]
	[[ ! -e a.lst ]]
	[[ ! -e b.lst ]]
	expect_no_temp_file
}

@test "--multiple fails when no output has the target extension" {
	: >a.txt
	run_convert "--multiple txt-to-lst a.txt"
	[[ "$status" -eq 1 ]]
	[[ ! -e a.lst ]]
	[[ ! -e a ]]
	expect_no_temp_file
}

@test "--multiple --force fails when the folder name is taken by a file" {
	echo "mine" >a
	printf '%s\n' one two >a.txt
	run_convert "--multiple txt-to-lst --force a.txt"
	[[ "$status" -eq 1 ]]
	[[ "$(cat a)" == "mine" ]]
	expect_no_temp_file
}

@test "--multiple refuses --output" {
	run_convert "--multiple txt-to-lst --output other.lst a.txt"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--output"* ]]
	[[ ! -e other.lst ]]
}

@test "--multiple refuses --stdout" {
	run_convert "--multiple txt-to-md --stdout a.txt"
	[[ "$status" -eq 1 ]]
	[[ "$output" == *"--stdout"* ]]
}

@test "removes the numbered frames of a failed conversion" {
	echo 'function txt-to-png() { echo frame >"${2:r}-0.png"; echo frame >"${2:r}-1.png" }' >>converters.zsh
	run_convert "txt-to-png a.txt"
	[[ "$status" -eq 1 ]]
	expect_no_temp_file
}
