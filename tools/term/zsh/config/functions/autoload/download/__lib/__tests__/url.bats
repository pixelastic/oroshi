bats_load_library 'helper'

setup() {
  bats_tmp_dir
  sourcePrefix="source '${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib/url.zsh'"
}

@test "prints the host in lowercase without port, userinfo, path or query" {
  bats_run_zsh "$sourcePrefix && __dlUrlHost 'https://user:pass@WWW.Example.com:8080/a/b?x=1#top'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "www.example.com" ]]
}

@test "prints the host of a URL that has only a query" {
  bats_run_zsh "$sourcePrefix && __dlUrlHost 'https://example.com?x=1'"
  [[ "$output" == "example.com" ]]
}

@test "prints the filename without query string or fragment" {
  bats_run_zsh "$sourcePrefix && __dlUrlFilename 'https://example.com/a/file.bin?token=x#top'"
  [[ "$output" == "file.bin" ]]
}

@test "decodes percent-encoded characters of the filename" {
  bats_run_zsh "$sourcePrefix && __dlUrlFilename 'https://example.com/my%20file.bin'"
  [[ "$output" == "my file.bin" ]]
}
