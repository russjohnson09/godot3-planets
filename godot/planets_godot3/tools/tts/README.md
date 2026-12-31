# tools/tts - pregenerated narration clips (Piper)

Build-time pipeline that renders each planet's spoken profile to
`assets/audio/tts/<id>.ogg` with [Piper](https://github.com/rhasspy/piper)
(MIT) - a local neural TTS. The app plays these as ordinary audio
streams ("Listen" on `planet_detail`); nothing TTS-related ships or
runs at runtime.

## Why pregenerated

- Every text in the app is static (planet data + quiz bank), so a
  runtime engine buys nothing over bundled clips.
- Zero APK weight beyond the oggs (~30KB/min), one consistent voice,
  no native plugin, no mic/network permission.
- On-device alternative if runtime speech is ever needed:
  `godot-tts` GDNative (MIT, wraps Android TTS / SAPI / AVSpeech) -
  but voice quality varies per device.

## Setup (Windows)

1. `curl -LO https://github.com/rhasspy/piper/releases/download/v1.3.0/piper_windows_amd64.zip`
   and extract to `piper_bin/` here (binary dir is gitignored).
2. Voice: `en_US-lessac-medium` (~63MB, gitignored):
   - `curl -LO https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/lessac/medium/en_US-lessac-medium.onnx`
   - same URL + `.onnx.json` for the config
3. `ffmpeg` on PATH (wav -> ogg). `GODOT3` names the Godot 3 binary.

## Generating

```bash
cd godot/planets_godot3
python tools/tts/build_clips.py
```

`dump_planets.gd` dumps `data/planets.gd` to JSON (single source of
truth); `build_clips.py` composes each planet's spoken profile from
that data - name, tagline, description, did-you-know - and renders
it through piper. Edit text in `planets.gd`, rerun, done.

New oggs need `.import` sidecars with `loop=false`: run
`--editor --quit`, set the flag, then delete the stale
`.import/*.oggstr` cache and rescan (Godot keys reimport on the
source-file hash, not sidecar edits).
