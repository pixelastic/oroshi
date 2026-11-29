bats_load_library 'helper'

setup() {
  libFolder="${OROSHI_ROOT}/tools/term/zsh/config/functions/autoload/download/__lib"
}

@test "wget prints a command line that resumes a partial file" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && dl-engine-wget-command 'https://example.com/file.bin'"
  [[ "$status" -eq 0 ]]
  [[ "$output" == "wget --continue 'https://example.com/file.bin'" ]]
}

@test "wget keeps a quote of the URL out of the shell syntax" {
  bats_run_zsh "source '$libFolder/engine-wget.zsh' && dl-engine-wget-command \"https://example.com/it's.bin\""
  [[ "$output" == "wget --continue 'https://example.com/it'\\''s.bin'" ]]
}

@test "anyflip prints a plain command line" {
  bats_run_zsh "source '$libFolder/engine-anyflip.zsh' && dl-engine-anyflip-command 'https://anyflip.com/abc/def'"
  [[ "$output" == "anyflip-downloader 'https://anyflip.com/abc/def'" ]]
}

@test "scribd runs its zsh function in an interactive zsh" {
  bats_run_zsh "source '$libFolder/engine-scribd.zsh' && dl-engine-scribd-command 'https://www.scribd.com/document/123/Title'"
  [[ "$output" == "zsh -ic 'scribd-pdf-download '\\''https://www.scribd.com/document/123/Title'\\'''" ]]
}

@test "youtube runs its zsh function in an interactive zsh" {
  bats_run_zsh "source '$libFolder/engine-youtube.zsh' && dl-engine-youtube-command 'https://www.youtube.com/watch?v=abc'"
  [[ "$output" == "zsh -ic 'youtube-video-download '\\''https://www.youtube.com/watch?v=abc'\\'''" ]]
}
