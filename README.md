> **NON-COMMERCIAL ONLY.** This project and everything bundled with
> it may be used, copied, and modified for **non-commercial purposes
> only** - personal, hobby, educational, and charitable use. Any
> commercial use is prohibited. License: **PolyForm Noncommercial
> 1.0.0** - see [LICENSE](LICENSE). Some bundled assets carry their
> own non-commercial-only terms; see
> [docs/assets/used/ASSETS.MD](docs/assets/used/ASSETS.MD).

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

# Run at the reference phone's size (Moto G Stylus 5G 2024,
# portrait 1080x2400 scaled to a window, camera/gesture insets on):
./scripts/run-at-size.sh phone

# Screenshot captures (needs a real display - Godot 3 headless
# does not render). Disposable previews for eyeballing:
./scripts/capture-screenshots.sh --local
# writes godot/planets_godot3/screenshots/local/phone/*.png
# Committed baselines come from the pinned Docker image only:
./scripts/capture-screenshots-docker.sh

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

## License

Non-commercial use only - **PolyForm Noncommercial 1.0.0**
([LICENSE](LICENSE)). Third-party assets keep their own licenses
(everything bundled must permit non-commercial use); see
[docs/assets/used/ASSETS.MD](docs/assets/used/ASSETS.MD) for the
per-asset list.
