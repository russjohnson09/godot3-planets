# tools/tts - pregenerated narration clips

Build-time pipeline that renders each planet's spoken profile to
`assets/audio/tts/<id>.ogg`. The app plays these as ordinary audio
streams ("Listen" on `planet_detail`); nothing TTS-related ships or
runs at runtime.

Two local engines are wired up. `TTS_ENGINE` forces one; unset,
build_clips.py auto-detects - kokoro when its package + model files
are present, piper otherwise:

- `kokoro` - [Kokoro-82M](https://github.com/hexgrad/kokoro)
  (Apache-2.0) via the `kokoro-onnx` python package. 54 voices
  across dialects (`KOKORO_VOICE`, default `jf_nezumi`; `af_*`/`am_*`
  US, `bf_*`/`bm_*` UK, plus es/fr/hi/it/ja/pt/zh), ~340MB model.
  `TTS_FX=phone_soft` applies a telephone-line ffmpeg chain
  (band-pass + 8kHz + gentle compand; `none` disables).
- `piper` - [Piper](https://github.com/rhasspy/piper) (MIT),
  voice `en_US-lessac-medium` (TTS_VOICE swaps models). ~63MB model,
  RTF ~0.05.

## Why pregenerated

- Every text in the app is static (planet data + quiz bank), so a
  runtime engine buys nothing over bundled clips.
- Zero APK weight beyond the oggs (~30KB/min), one consistent voice,
  no native plugin, no mic/network permission.
- On-device alternative if runtime speech is ever needed:
  `godot-tts` GDNative (MIT, wraps Android TTS / SAPI / AVSpeech) -
  but voice quality varies per device.

## Generating (Docker - preferred)

`Dockerfile.tts` at repo root pins the whole toolchain (Godot 3.6
headless, piper 2023.11.14-2, kokoro-onnx, ffmpeg):

```bash
sh scripts/generate-tts-docker.sh             # kokoro clips (default)
docker run --rm -e TTS_ENGINE=piper \
  -v <repo>/godot/planets_godot3:/work planets-tts
```

`tools/tts/generate.sh` is the in-container entrypoint: clips, then
an editor import scan that waits for the `.oggstr` cache files
(`--editor --quit` races the scan thread - see its comment), then
forces `loop=false` sidecars and rescans.

## Generating (Windows local)

1. `curl -LO https://github.com/rhasspy/piper/releases/download/2023.11.14-2/piper_windows_amd64.zip`
   and extract to `piper_bin/` here (binary dir is gitignored).
2. Piper voice: `en_US-lessac-medium` (~63MB, gitignored):
   - `curl -LO https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/lessac/medium/en_US-lessac-medium.onnx`
   - same URL + `.onnx.json` for the config
3. Kokoro (optional): `pip install kokoro-onnx soundfile`, then
   `kokoro-v1.0.onnx` + `voices-v1.0.bin` from the kokoro-onnx
   `model-files-v1.1` GitHub release (both gitignored).
4. `ffmpeg` on PATH (wav -> ogg). `GODOT3` names the Godot 3 binary.

```bash
cd godot/planets_godot3
sh tools/tts/generate.sh                    # kokoro (default)
TTS_ENGINE=piper sh tools/tts/generate.sh   # piper
```

## How it works

`dump_planets.gd` dumps `data/planets.gd` to JSON (single source of
truth); `build_clips.py` composes each planet's spoken profile from
that data - name, tagline, description, stats, did-you-know - and
renders it through the selected engine. `PRONUNCIATIONS` in
build_clips.py holds spoken-text respellings for words the engine
mispronounces (e.g. "lead" the metal -> "led"); the display text is
untouched. Edit text in `planets.gd`, rerun, done.
