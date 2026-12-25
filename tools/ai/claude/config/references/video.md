# Video helpers

Use these helpers instead of raw `ffmpeg` pipelines on video.

- `avi2mp4`: Convert avi files to mp4
- `mkv2mp4`: Convert an mkv file to its mp4 format
- `mkv2srt`: Get SRT subtitles from MKV files, extracting the embedded track or
  else transcribing the audio
- `mp4-min`: Compress MP4 files using H.264 and MP3
- `mp42avi`: Convert an MP4 file to AVI format
- `mp42gif`: Convert mp4 files into gif files
- `mp42mp3`: Extract audio from an MP4 file as MP3
- `mp42srt`: Transcribe MP4 files into SRT subtitles, with `subtitle-generate`
- `subtitle-is-synced`: Tell whether an SRT file is in sync with the audio of
  its video
- `subtitle-search`: List the subtitle candidates of a video, ranked by score,
  as JSON
- `subtitle-sync`: Re-sync an SRT file against the audio of its video, and
  rewrite the file
- `subtitle-sync-score`: Print the sync score of an SRT file against the audio
  of its video
- `subtitle-sync-video`: Print the video to sync an SRT file against
- `vcd2mpg`: Convert VCD .bin files to .mpg format
- `video-compress-mobile`: Compress videos to fit on a small mobile screen
- `video-convert`: Convert one video into another format, as H.264 and AAC for
  an MP4
- `video-dimensions`: Outputs dimensions of one video
- `video-duration`: Output the duration of a video, in human-readable format
- `video-has-sound`: Check if a video file has an audio stream
- `video-index-fix`: Repair a video file by fixing its index
- `video-info`: Return video info from a video file
- `video-screenshot`: Extract screenshot(s) from a video at specific timestamps
- `video-split`: Extract subparts of a given video
- `video-stream-audio-current`: Display the current default audio stream
- `video-stream-audio-list`: List all audio streams
- `video-stream-audio-list-raw`: List all audio streams in raw form
- `video-stream-audio-remove`: Remove an audio stream
- `video-stream-audio-switch`: Change which audio stream is the default one
- `video-stream-list`: Display the various streams of the video
- `video-stream-remove`: Remove streams from a video file
- `video-subtitle-add`: Embed an SRT as a new subtitle track of an MKV, keeping
  every other track
- `video-subtitle-extract`: Extract an embedded subtitle track of MKV files into
  SRT files, the first text track or one picked with `--english` or `--french`
- `video-subtitle-find`: Print the index of the subtitle track matching a
  language and name, with `--english` and `--french` shortcuts (French by
  default)
- `video-subtitle-list`: List the subtitle tracks of a video, as JSON
- `video-subtitle-remove`: Remove a subtitle track from an MKV, keeping every
  other track
- `video-subtitle-replace`: Replace the content of an existing subtitle track of
  an MKV, keeping every other track
- `video-thumbnail`: Generate a 4x4 contact sheet thumbnail from a video
- `video-volume-increase`: Re-encode volume in a video to make it louder
- `wmv2mp4`: Convert wmv files to mp4

If unsure about flags, run `<helper> --help`.
