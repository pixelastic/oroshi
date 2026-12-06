# Audio helpers

Use these helpers instead of raw `ffmpeg` pipelines on audio.

- `audio-duration`: Get the duration of an audio/video file in seconds
- `audio-play`: Play an audio file
- `audio-play-oroshi`: Play a sound from the oroshi sounds directory
- `audio-split`: Split an audio file at silence boundaries
- `audio-trim`: Trim silence from the beginning and end of audio files
- `mp32json`: Extract MP3 metadata as JSON
- `mp32vtt`: Convert an MP3 audio file to a VTT subtitle file using OpenAI's
  Whisper API
- `ogg2mp3`: Convert OGG files to MP3, next to the source (source is kept)

If unsure about flags, run `<helper> --help`.
