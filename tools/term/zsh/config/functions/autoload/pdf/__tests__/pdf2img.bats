bats_load_library 'helper'

setup() {
	bats_tmp_dir
	export APPIMAGE_EXTRACT_AND_RUN=1
	# Two pages: red, then blue
	magick -size 20x20 xc:red -size 20x20 xc:blue "$BATS_TMP_DIR/a.pdf"
}

# Run pdf2img from the folder of the PDF files
# zsh starts inside the repository, so it loads the helpers of this worktree
run_pdf2img() {
	cd "$BATS_TEST_DIRNAME" || return 1
	bats_run_zsh "cd $BATS_TMP_DIR; pdf2img $*"
	cd "$BATS_TMP_DIR" || return 1
}

# Print the color of the center pixel of an image
color() {
	magick "$1" -gravity center -crop 1x1+0+0 -format '%[hex:p{0,0}]' info:
}

@test "pdf2img writes one PNG per page in a folder" {
	run_pdf2img "a.pdf"
	[[ "$status" -eq 0 ]]
	[[ "$(color a/a-01.png)" == FF0000* ]]
	[[ "$(color a/a-02.png)" == 0000FF* ]]
}

@test "pdf2img --jpg writes JPG pages" {
	run_pdf2img "--jpg a.pdf"
	[[ "$status" -eq 0 ]]
	[[ -f a/a-01.jpg ]]
	[[ -f a/a-02.jpg ]]
}

@test "pdf2img writes only the given page, next to the source" {
	cd "$BATS_TEST_DIRNAME" || return 1
	bats_run_zsh "pdf2img $BATS_TMP_DIR/a.pdf 2"
	cd "$BATS_TMP_DIR" || return 1
	[[ "$status" -eq 0 ]]
	[[ "$(color a.png)" == 0000FF* ]]
	[[ ! -e a ]]
	[[ "$(find . -name "*.p*" -printf "%f\n" | sort)" == "$(printf "%s\n" a.pdf a.png)" ]]
}

@test "pdf2img refuses several page arguments" {
	run_pdf2img "a.pdf 1 2"
	[[ "$status" -eq 1 ]]
	[[ ! -e a.png ]]
	[[ ! -e a ]]
}
