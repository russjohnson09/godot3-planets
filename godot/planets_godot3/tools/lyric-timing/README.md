# Lyric timing

Dev tooling that produces timestamped lyrics for the bundled songs
(`assets/audio/*.ogg`) so the app can highlight the current line
while the song plays. Two approaches live here; the ASR one won.

## Approaches

### Forced alignment (aeneas + espeak-ng)

`aeneas` aligns a KNOWN text to audio. It synthesizes the text with
a TTS engine (espeak-ng), extracts MFCC features from both the
synthetic reference and the real recording, then uses dynamic time
warping to map each text fragment onto the audio timeline.

- https://github.com/readbeyond/aeneas
- https://www.readbeyond.it/aeneas/
- https://en.wikipedia.org/wiki/Dynamic_time_warping
- https://en.wikipedia.org/wiki/Mel-frequency_cepstrum
- https://github.com/espeak-ng/espeak-ng
- https://en.wikipedia.org/wiki/ESpeak
- Related, heavier: https://montreal-forced-aligner.readthedocs.io/

**It did not work for these songs**: the recordings interleave a
chorus that the published lyric sheets omit, so the assumed text
mismatched the audio and the tail fragments collapsed to zero
duration. Forced alignment only helps when the input text is
exactly what is sung.

Setup notes (Windows):

- aeneas 1.7.3 is Python <=3.11 only: its setup.py needs
  `numpy.distutils` (removed in numpy 2.x, and numpy<2 has no
  Python 3.12+ wheels) and `setuptools<60`.
- Working recipe: `uv venv --python 3.11 .venv`, then
  `uv pip install "numpy<2" "setuptools<60" wheel`, then
  `AENEAS_WITH_CDTW=False AENEAS_WITH_CMFCC=False AENEAS_WITH_CEW=False
  uv pip install --no-build-isolation aeneas` (the env vars skip the
  optional C extensions, which fail to link on Windows; pure-Python
  mode is slower but fine for 2-minute songs).
- The espeak wrapper subprocess-calls `espeak` literally, which
  Windows resolves only to `espeak.exe` - so `bin/espeak.exe` here
  is a copy of `espeak-ng.exe`, with `ESPEAK_DATA_PATH` pointed at
  `"C:\Program Files\eSpeak NG\espeak-ng-data"`.
- Runnable module is `aeneas.tools.execute_task` (not
  `aeneas.executetask` - that one is the task engine).

### ASR transcription (faster-whisper) - what actually worked

OpenAI Whisper is a speech-recognition model: an encoder-decoder
Transformer trained on 680k hours of weakly labeled web audio.
It takes 30-second log-mel spectrogram windows and decodes them
into text tokens; with `word_timestamps=True` it also emits
per-word times (derived from the model's cross-attention weights
plus a DTW smoothing pass), which is what we want for karaoke.

`faster-whisper` is a reimplementation on CTranslate2 (an optimized
inference engine for Transformer models) - same weights, ~4x
faster, int8-quantized on CPU. The `base` model (~150 MB download,
cached under `~/.cache/huggingface/hub`) is enough for clear
children's songs; `small`/`medium` are more accurate if a
transcription mishears a word (it happened once: "thought" ->
"fought" - correct it against the published lyrics, keep the
timings).

- https://en.wikipedia.org/wiki/Whisper_(speech_recognition_system)
- https://github.com/openai/whisper
- https://arxiv.org/abs/2212.04356 (the Whisper paper)
- https://github.com/SYSTRAN/faster-whisper
- https://opennmt.net/CTranslate2/
- https://en.wikipedia.org/wiki/Speech_recognition
- https://en.wikipedia.org/wiki/Mel-frequency_cepstrum
- https://en.wikipedia.org/wiki/Mel_scale

## Usage

```bash
# System Python 3.13 env: pip install faster-whisper
# (aeneas needs the separate .venv above; whisper does not)

ffmpeg -v quiet -i ../../assets/audio/in_our_solar_system.ogg \
    -f f32le -ac 1 -ar 16000 - > audio16k.raw
python -c "..."   # decode via numpy, transcribe with
                  # word_timestamps=True -> *.whisper.json
```

`in_our_solar_system.whisper.json` holds the raw segment + word
timings from the model. Curate it into the shipped lyrics file
(correct misheard words against the published lyrics; keep the
times).

### Can the known lyrics help the transcription?

Tested on `in_our_solar_system.ogg` - three runs:

- **Unprompted** (`initial_prompt=None`): clean result - 15
  well-bounded segments, no hallucination, one mishearing
  ("thought" -> "fought"). Best raw output.
- **`initial_prompt=<full lyrics>`**: fixed the mishearing and
  normalized phrasing to the prompted text, BUT merged several
  segments into one block AND hallucinated a repeated chorus loop
  during the instrumental tail (no vocals at ~108-123s). Prompt
  conditioning makes whisper see lyrics where there are none.
- **`initial_prompt` + `vad_filter=True`**: badly degraded - the
  Silero VAD is trained on speech, not singing, and chopped most of
  the vocal content out entirely. Don't use VAD on sung audio.

Conclusion: feed lyrics to whisper only as post-hoc correction -
take the UNPROMPTED run's segment/word times and snap the text to
the canonical lyrics. Possible second pass (deferred): rebuild an
accurate lyrics file (including the chorus repeats whisper found)
and re-run aeneas for cross-validated timings - forced alignment
works fine once the input text matches what is actually sung.

### Why decode through ffmpeg instead of PyAV

faster-whisper's built-in decoder uses PyAV; `av>=19` removed the
`metadata_errors` kwarg and breaks faster-whisper 1.2.1. Decoding
to 16 kHz mono f32 PCM via ffmpeg and passing a numpy array to
`transcribe()` sidesteps PyAV entirely.

## Files

- `lyrics_*.txt` - published lyrics (reference text for alignment)
- `*.whisper.json` - raw transcription output (segments + words)
- `.venv/` - aeneas Python 3.11 venv (gitignored)
- `bin/espeak.exe` - espeak-ng renamed for aeneas (gitignored)
- `audio*.raw`, `rms.*` - scratch decode/energy dumps (gitignored)
- `map_*.json` - aeneas sync maps (kept; shows the mismatch)
