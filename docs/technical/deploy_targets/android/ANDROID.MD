# Android as the primary deploy target

Primary target: **Android phones**, portrait. Adapted from
`godot3-solitaire`'s pipeline; this project has no GDNative library,
so no NDK or Rust toolchain is involved in the export.

## Reference device

**Moto G Stylus 5G (2024)** - the same reference phone godot3-solitaire
targets (its "boston" device-tree geometry), held **portrait** here:

| Property | Value |
|---|---|
| Panel | 2400x1080 (20:9) -> **portrait canvas 1080x2400** |
| Camera cutout | punch-hole, ~105px deep at the **top** edge in portrait (`config_mainBuiltInDisplayCutout` is a 100x105px region) |
| Gesture bar | ~60px at the **bottom** edge (24dp at 2.5 density) |
| Portrait safe insets | `0,105,0,60` = left, top, right, bottom |

This device size is the ONLY screenshot baseline target
(`screenshots/phone/`): the capture runs at the full 1080x2400
canvas with `PLANETS_SAFE_INSETS=0,105,0,60` so baselines cover the
real system-UI zones.

### Previewing the device on desktop (Windows/Linux)

```bash
./scripts/run-at-size.sh phone      # 1080x2400 canvas at 0.5x = 540x1200 window
./scripts/run-at-size.sh phone --insets 0,105,0,60   # override insets
./scripts/run-at-size.sh 540x960                     # arbitrary canvas, 1:1
```

`PLANETS_WINDOW=phone` makes `main.gd` render at the real canvas
size scaled to the window (fonts/layout are pixel-faithful, not just
ratio-faithful) and applies the preset insets; `PLANETS_SCALE` /
`PLANETS_SAFE_INSETS` override either half. On real Android,
`OS.get_window_safe_area()` supplies the insets directly -
`main.gd`'s `_apply_safe_area` maps them to canvas units.

## What the project already does for Android

- `main.gd` applies `OS.get_window_safe_area()` to the screen
  margins so notches and gesture bars don't cover content.
- Back button: `ui_cancel` includes `KEY_BACK` (scancode 16777280).
  `main.gd`'s `_unhandled_input` pops back to the planet list, and
  quits at the list.
- `project.godot` locks `window/handheld/orientation="portrait"`;
  the preset also sets `screen/orientation=1` (portrait) and
  `screen/immersive_mode=true`.
- Godot's touch-to-mouse emulation (on by default) feeds taps into
  Button `pressed` signals - no touch-specific code needed.

## Toolchain

- Android SDK (the GitHub runner provides it at
  `$ANDROID_SDK_ROOT`; locally it is configured in Godot's
  `Editor > Editor Settings > Export > Android` together with
  `java_sdk_path` and a debug keystore).
- Godot 3.6 editor + matching export templates.

## Release signing

**One key per project.** Android's install identity is package name
+ key; a dedicated key limits blast radius if it leaks.

The release keystore is generated once, then reused for every
release export so the installed app can be updated:

```bash
./scripts/create-release-keystore.sh   # -> keystores/release.keystore
```

(set `RELEASE_KEY_ALIAS`/`RELEASE_KEY_PASSWORD` to run
non-interactively).

- `keystores/` is **gitignored** and lives at repo root - outside
  `godot/` so it can never be bundled into an export.
- `export_presets.cfg` **is committed**, but all `keystore/*` fields
  stay empty in the committed file - credentials are injected at
  export time and must never be committed.
- To export a signed release locally, inject the three fields before
  the export - the same trick CI uses:

  ```bash
  PW=$(cat keystores/release-password.txt)
  cd godot/planets_godot3
  sed -i 's|^keystore/release=""|keystore/release="../../keystores/release.keystore"|;
          s|^keystore/release_user=""|keystore/release_user="release"|;
          s|^keystore/release_password=""|keystore/release_password="'"$PW"'"|' \
      export_presets.cfg
  godot --path . --export "Android" dist/planet-learner-release.apk
  ```

  Afterwards restore the fields to `""` before committing
  (`git checkout -- export_presets.cfg`).
- **CI always release-exports** (no debug APKs): `export-all.yml`
  decodes the `ANDROID_KEYSTORE_BASE64` repo secret into
  `keystores/release.keystore` and injects `ANDROID_KEY_ALIAS` /
  `ANDROID_KEY_PASSWORD` into the preset before `--export`. If any
  of the three secrets is missing the job fails loudly.
- **Back up the keystore and its password together.** Losing either
  means existing installs can never be updated.

## Export preset settings

| Field | Value |
|---|---|
| platform | Android |
| export_filter / exclude_filter | all_resources; `res://tests/*` |
| architectures | arm64-v8a + armeabi-v7a |
| package/unique_name | `dev.planets.learner` |
| version/name | synced from `version.txt` by CI |
| screen/orientation | 1 (portrait) |
| screen/immersive_mode | true |
| keystore/debug* | empty (editor-settings debug keystore signs it) |
| keystore/release* | empty in the committed file - inject at export time |

Then:

```bash
godot --path godot/planets_godot3 \
    --export-debug "Android" dist/planet-learner-debug.apk
adb install -r dist/planet-learner-debug.apk
```

`scripts/build-debug-apk.sh` does this with a `.debug`-suffixed
package name so it installs side-by-side with a release install.

Verify the signer with `apksigner verify --print-certs` - should
print `CN=planet-learner` for release builds.

## What to verify on a device

- [ ] APK installs and launches; portrait lock holds; status bar and
      gesture bar don't cover the top bar or footer
- [ ] Planet discs are sharp; list scrolls smoothly
- [ ] Tap targets comfortable; Back pops to the list and quits at it
- [ ] Quiz round: answers lock, feedback shows, score tallies,
      Play Again reshuffles
