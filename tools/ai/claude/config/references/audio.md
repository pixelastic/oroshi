# Audio helpers

Use these helpers instead of raw `ffmpeg` pipelines on audio.

- `audio-convert`: Convert an audio or video file into an audio file, as a
  high-quality MP3 for an MP3 output
- `audio-duration`: Get the duration of an audio/video file in seconds
- `audio-play`: Play an audio file
- `audio-play-oroshi`: Play a sound from the oroshi sounds directory
- `audio-split`: Split an audio file at silence boundaries
- `audio-trim`: Trim silence from the beginning and end of audio files
- `mp32json`: Extract MP3 metadata into a .json file. Pass `--stdout` to print
  the JSON instead
- `mp32srt`: Transcribe MP3 files into SRT subtitles, with `subtitle-generate`
- `mp32vtt`: Convert an MP3 audio file to a VTT subtitle file using OpenAI's
  Whisper API
- `ogg2mp3`: Convert OGG files to MP3, next to the source (source is kept)
- `subtitle-delay`: Shift every cue of an SRT file, and rewrite the file
- `subtitle-generate`: Transcribe the audio of mp3, wav, mp4 and mkv files into
  SRT subtitles. An mkv is always transcribed, never read for subtitle tracks
- `subtitles-are-aligned`: Tell whether a candidate SRT file has the same cue
  timings as a reference
- `wav2srt`: Transcribe WAV files into SRT subtitles, with `subtitle-generate`

If unsure about flags, run `<helper> --help`.
