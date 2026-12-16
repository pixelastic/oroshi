# mic2txt speech-to-text services

`mic2txt` records the microphone and sends the audio to a transcription service,
chosen through the `mic2txt-model` script.

## Services in use

| Service     | Notes                                                     |
| ----------- | --------------------------------------------------------- |
| Together AI | Whisper large-v3. Fast, good frenglish. ~$0.1/h.          |
| Groq        | Same as Together, but no available pay-as-you-go. ~$0.1/h |
| Parakeet    | Slower, but local.                                        |

## Services tried and dropped

| Service      | Why it is not used                              |
| ------------ | ----------------------------------------------- |
| Fireworks AI | No longer has audio models                      |
| Deepgram     | Poor frenglish quality                          |
| OpenAI       | Slow                                            |
| Mistral      | Good french quality, but $0.25/h. Also slower.  |
| Soniox       | Slow, complex (need 4 requests instead of one). |
| AssemblyAI   | Expensive ($0.30/h)                             |
