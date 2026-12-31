# godot3-planets

Planet Learner - an offline Android learning app for the eight
planets. Browse each planet's facts, then take a multiple-choice
quiz. No online features.

Modeled on `godot3-solitaire`'s layout and export pipeline, but pure
GDScript - no GDNative/Rust core (a learning tool has no rules
engine worth a native library).

## Layout

- **`godot/planets_godot3/`** - Godot 3.6 (GLES2) project:
  `main.tscn`/`main.gd` is the screen manager (list / detail / quiz),
  `data/planets.gd` the display-independent planet data,
  `planets/` the list/detail scenes, `quiz/` the quiz scene and
  question bank, `tests/` the headless smoke tests. Planet textures
  and app icons are generated art - regenerate with
  `python scripts/generate-planet-art.py`.
- **`scripts/`** - thin helpers: `generate-planet-art.py`,
  `build-debug-apk.sh`, `create-release-keystore.sh`.
- **`docs/`** - `technical/deploy_targets/android/ANDROID.MD`
  (toolchain, signing, secrets), `assets/used/` (asset provenance).

## Build and test

```bash
# One-time asset import (regenerates .import/):
godot3 --path godot/planets_godot3 --editor --quit --audio-driver Dummy

# Headless smoke tests:
(cd godot/planets_godot3 && ./test.sh)

# Signed release APK (needs the keystore + credentials injected -
# see docs/technical/deploy_targets/android/ANDROID.MD), or a
# debug-signed side-by-side APK:
./scripts/build-debug-apk.sh
```

`version.txt` is the single version source of truth: the release
workflow derives the git tag (`v<version>`) and syncs the Android
`version/name` from it. Cutting a release = bump `version.txt`;
`release.yml` on merge to main exports all presets and publishes a
tagged GitHub release.
