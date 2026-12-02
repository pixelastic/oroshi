bats_load_library 'helper'

setup() {
  libFolder="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib"
}

@test "wget prints a command line that resumes a partial file" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && __dlEngineWgetCommand 'https://example.com/file.bin'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "wget --continue --output-document 'file.bin' 'https://example.com/file.bin'" ]]
}

@test "wget keeps a quote of the URL out of the shell syntax" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && __dlEngineWgetCommand \"https://example.com/it's.bin\""
  [[ "$output" == "wget --continue --output-document 'it'\\''s.bin' 'https://example.com/it'\\''s.bin'" ]]
}

@test "wget names the file without the query string of the URL" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && __dlEngineWgetCommand 'https://example.com/file.bin?token=secret'"
  [[ "$output" == "wget --continue --output-document 'file.bin' 'https://example.com/file.bin?token=secret'" ]]
}

@test "wget lets the server name the file when the URL has no filename" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && __dlEngineWgetCommand 'https://example.com/'"
  [[ "$output" == "wget --continue 'https://example.com/'" ]]
}

@test "anyflip prints a plain command line" {
  bats_run_zsh "source '$libFolder/engine-anyflip.zsh' && __dlEngineAnyflipCommand 'https://anyflip.com/abc/def'"
  [[ "$output" == "anyflip-downloader 'https://anyflip.com/abc/def'" ]]
}

@test "scribd runs its zsh function in an interactive zsh" {
  bats_run_zsh "source '$libFolder/engine-scribd.zsh' && __dlEngineScribdCommand 'https://www.scribd.com/document/123/Title'"
  [[ "$output" == "zsh -ic 'scribd-pdf-download '\\''https://www.scribd.com/document/123/Title'\\'''" ]]
}

@test "youtube runs its zsh function in an interactive zsh" {
  bats_run_zsh "source '$libFolder/engine-youtube.zsh' && __dlEngineYoutubeCommand 'https://www.youtube.com/watch?v=abc'"
  [[ "$output" == "zsh -ic 'youtube-video-download '\\''https://www.youtube.com/watch?v=abc'\\'''" ]]
}

@test "wget can run on a remote host" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && __dlEngineWgetCanRunRemote"
  [[ "$status" -eq 0 ]]
}

@test "the site engines cannot run on a remote host" {
  local engine
  for engine in scribd youtube anyflip; do
    bats_run_zsh "source '$libFolder/engine-$engine.zsh' && __dlEngine${engine^}CanRunRemote"
    [[ "$status" -ne 0 ]]
  done
}
