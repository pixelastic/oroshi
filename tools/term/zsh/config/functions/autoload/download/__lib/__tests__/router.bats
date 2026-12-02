bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/router.zsh'"
}

@test "routes a plain https URL to the wget engine" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'https://example.com/file.bin'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "wget" ]]
}

@test "routes a plain http URL to the wget engine" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'http://example.com/file.bin'"
  [[ "$output" == "wget" ]]
}

@test "routes a scribd URL to the scribd engine" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'https://www.scribd.com/document/123/My-Doc'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "scribd" ]]
}

@test "routes a youtube URL to the youtube engine" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'https://www.youtube.com/watch?v=abc'"
  [[ "$output" == "youtube" ]]
}

@test "routes an anyflip URL to the anyflip engine" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'https://anyflip.com/abc/def'"
  [[ "$output" == "anyflip" ]]
}

@test "does not route a host that only ends like a known host" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'https://notscribd.com/file.bin'"
  [[ "$output" == "wget" ]]
}

@test "fails with a message on a URL with no scheme" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'example.com/file.bin'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"example.com/file.bin"* ]]
}

@test "fails with a message on an unsupported scheme" {
  bats_run_zsh "$sourcePrefix && __dlRoute 'ftp://example.com/file.bin'"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"ftp://example.com/file.bin"* ]]
}
