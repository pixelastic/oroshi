bats_load_library 'helper'

setup() {
	bats_tmp_dir
	# Stub the secret store: only WHATFONTIS_API_KEY is stored
	secret-read() { [[ "$1" == WHATFONTIS_API_KEY ]] && printf "test-key"; }
	bats_mock secret-read
	# Create a tiny test image
	magick -size 10x10 xc:white "$BATS_TMP_DIR/test.png"
}

# API key validation

@test "exits non-zero when the WHATFONTIS_API_KEY secret is missing" {
	curl() { :; }
	secret-read() {
		echo "Unknown secret $1, set it with: secret-write $1" >&2
		return 1
	}
	bats_mock curl secret-read

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	[[ "$status" -ne 0 ]]
}

@test "prints the secret-read error when the secret is missing" {
	curl() { :; }
	secret-read() {
		echo "Unknown secret $1, set it with: secret-write $1" >&2
		return 1
	}
	bats_mock curl secret-read

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	[[ "$output" == *"secret-write WHATFONTIS_API_KEY"* ]]
}

# JSON output

@test "outputs valid JSON array on success" {
	curl() {
		echo '[{"title":"Roboto","url":"https://example.com","type":"free","site":"google","image":"x","image1":"x","image2":"x"}]'
	}
	bats_mock curl

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	[[ "$status" -eq 0 ]]
	echo "$output" | jq empty
}

@test "each element has title, url, type, and site keys" {
	curl() {
		echo '[{"title":"Roboto","url":"https://example.com","type":"free","site":"google","image":"x","image1":"x","image2":"x"}]'
	}
	bats_mock curl

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	local keys
	keys=$(echo "$output" | jq -r '.[0] | keys[]' | sort)
	[[ "$keys" == $'site\ntitle\ntype\nurl' ]]
}

# API call

@test "sends image as base64 in the request" {
	curl() {
		echo "$@" > "$BATS_TMP_DIR/curl_args.txt"
		echo '[]'
	}
	bats_mock curl

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	local args
	args=$(cat "$BATS_TMP_DIR/curl_args.txt")
	[[ "$args" == *"IMAGEBASE64=1"* ]]
	[[ "$args" == *"urlimagebase64="* ]]
}

@test "passes limit=10 and FREEFONTS=1 to the API" {
	curl() {
		echo "$@" > "$BATS_TMP_DIR/curl_args.txt"
		echo '[]'
	}
	bats_mock curl

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	local args
	args=$(cat "$BATS_TMP_DIR/curl_args.txt")
	[[ "$args" == *"limit=10"* ]]
	[[ "$args" == *"FREEFONTS=1"* ]]
}

@test "sends the WHATFONTIS_API_KEY secret as API_KEY form field" {
	curl() {
		echo "$@" > "$BATS_TMP_DIR/curl_args.txt"
		echo '[]'
	}
	bats_mock curl

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	[[ "$(cat "$BATS_TMP_DIR/curl_args.txt")" == *"API_KEY=test-key"* ]]
}

@test "does not call the API when the secret is missing" {
	curl() { echo "called" > "$BATS_TMP_DIR/curl_called.txt"; }
	secret-read() { return 1; }
	bats_mock curl secret-read

	bats_run_zsh "img-extract-fonts $BATS_TMP_DIR/test.png"
	[[ ! -f "$BATS_TMP_DIR/curl_called.txt" ]]
}
