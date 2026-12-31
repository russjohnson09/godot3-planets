# AGENTS.md

You are an agent working in this repository. This file holds general
guidance for tasks across the codebase.

This repo is modeled on `godot3-solitaire` - same layout and export
pipeline, minus the Rust core: Planet Learner is a pure-GDScript
Godot 3.6 (GLES2) project.

## Repository structure

- **`docs/`** - `technical/deploy_targets/android/ANDROID.MD`
  (toolchain, signing, secrets), `assets/used/` (asset provenance).
- **`godot/planets_godot3/`** - the Godot project:
  - `main.tscn`/`main.gd` - screen manager. One child of
    `Margin/ScreenHost` at a time (`planet_list`, `planet_detail`,
    `quiz`); `ui_cancel` pops back to the list, quits at the list.
  - `data/planets.gd` - display-independent planet data (single
    source of truth for names, stats, textures).
  - `planets/` - `planet_list`/`planet_row`/`planet_detail`/
    `fact_row` scenes.
  - `quiz/` - `quiz` scene + `questions.gd` question bank.
  - `tests/` - headless `test_*.gd` scripts (see below).
  - `version.txt`/`release_date.txt` - **generated at export time,
    never committed** (gitignored). Git tags are the version source
    of truth: `release.yml` on merge to main takes the latest remote
    `v*` tag, bumps the patch, exports all presets and publishes a
    tagged GitHub release (every merge releases; real failures still
    fail). `export-all.yml` stamps both files plus the Android
    `version/name`+`version/code` so tag, APK and the in-game
    footer agree. Local runs show `dev`; screenshot captures stamp
    fixed values (`v1.0.0 2027-01-01`) so baselines stay
    deterministic. To raise the floor (e.g. a `1.1.0` milestone)
    push a `v*` tag by hand.

### Screens, not scene changes

`main.gd` swaps screens inside `ScreenHost` (`show_list()` /
`show_detail(index)` / `show_quiz()`); screens only emit signals
(`planet_selected`, `quiz_requested`, `back_requested`) - they never
navigate themselves. Add new screens the same way.

## Testing

Godot 3 has no `--headless` or `--import` flag: headless runs use
`xvfb-run`, and the `--editor --quit` scan is what regenerates the
`.import/` cache (`godot/planets_godot3/import.sh` wraps it).
House style is dependency-free checks: a script that `extends
SceneTree`, run with `godot3 -s`, exiting 0/1 for CI gating.

```bash
# One-time (regenerates .import/ cache):
xvfb-run -a godot3 --editor --quit --path godot/planets_godot3
# Then run the test script(s):
xvfb-run -a godot3 --path godot/planets_godot3 \
  -s res://tests/test_<name>.gd --audio-driver Dummy
```

Conventions for new tests:

- Put them in `tests/` inside the project; name `test_*.gd`; add the
  script to `test.sh`.
- Drive checks through the real scene where practical
  (`load("res://main.tscn").instance()`), and unit-test pure logic
  (`data/planets.gd`, `quiz/questions.gd`) directly.
- Print `ok -`/`FAIL -` per check and `quit(0)`/`quit(1)` at the end
  so the exit code is meaningful.
- Keep tests headless-safe: no rendering assumptions, no real audio
  device (the Dummy audio driver is fine).

## Screenshots (visual diff)

Modeled on godot3-solitaire's pipeline.

- `tools/capture_screenshots.tscn` renders the real `main.tscn`
  through seven deterministic states (menu, menu with song playing
  + live lyrics, list, Saturn detail, seeded quiz, answered
  question, result panel; fixed `PLANETS_SCREENSHOT_SEED`, default
  1) and saves PNGs under `screenshots/phone/` - the ONLY target: the reference device is
  the Moto G Stylus 5G (2024) at its real **portrait** canvas
  1080x2400, with `PLANETS_SAFE_INSETS=0,105,0,60` faking its
  camera cutout + gesture bar (see
  `docs/technical/deploy_targets/android/ANDROID.MD`).
- **Two ways to capture.** `scripts/capture-screenshots.sh --local`
  runs natively and writes disposable previews to
  `screenshots/local/` (gitignored) - the fast loop for eyeballing
  a layout or letting an agent read the PNGs. It is NOT
  byte-stable, so never commit its output.
  `scripts/capture-screenshots-docker.sh` is the CI-equivalent: it
  captures inside the pinned `Dockerfile.visual` image (llvmpipe +
  pinned FreeType = byte-stable) into the committed baseline dirs.
- `screenshots/` carries a `.gdignore` so the editor never imports
  it - captured PNGs are visual-diff baselines, not game assets
  (also keeps them out of exports; the presets also exclude
  `res://tools/*` and `res://tests/*`).
- **UI changes update baselines.** Any change that alters what a
  screen looks like must regenerate the committed baselines in the
  same change: run `scripts/capture-screenshots-docker.sh` (or the
  `update-snapshots` workflow_dispatch on `visual.yml`) and commit
  the diff. The visual-diff check on PRs compares against them
  pixel-tolerantly (`tools/image_diff.gd` - llvmpipe is not
  byte-stable across CPU ISAs).
- Godot 3's headless mode does not render: captures need Xvfb (the
  script wraps `xvfb-run` when present) or a real display.
- **Device previews on desktop**: `scripts/run-at-size.sh phone`
  runs the app at the reference phone's portrait canvas scaled to a
  window (via `PLANETS_WINDOW`, `PLANETS_SCALE`,
  `PLANETS_SAFE_INSETS` in `main.gd`).

## GDScript conventions

- Do **not** use `:=` type inference in `.gd` files. Use an explicit
  type (`var count: int = Planets.count()`) or a plain untyped
  `var x = ...` (Variant) instead.
- Do **not** construct engine objects ad hoc with `Label.new()`,
  `TextureRect.new()`, etc. in game code. Put the node in a `.tscn`
  scene and instance it (`planets/fact_row.tscn` is the pattern) so
  styling and layout live in the scene where they can be edited in
  the inspector.
- This is Godot **3.x** - do not use Godot 4 API names (e.g. Control
  position is `rect_position`, not `.position`; minimum size is
  `rect_min_size`).

## Readability

- **Names carry meaning.** Prefer domain terms; a reader should not
  have to expand an abbreviation mentally.
- **Comments explain *why*, not *what*.** Reserve them for
  non-obvious invariants and workarounds.
- **ASCII only** in code and documentation - no unicode punctuation
  (`->` not an arrow char, `-` not an em/en dash).
- **Match the file you're in.** Follow the surrounding naming,
  structure, and idioms.

## Assets

Planet textures and app icons are **generated art** - procedural
Pillow output from `scripts/generate-planet-art.py` (deterministic
seed; rerun to regenerate). Lato fonts under `assets/fonts/` are
SIL OFL (see that folder's README + OFL.txt). Audio under
`assets/audio/` is per-file licensed for non-commercial use (see
that folder's README).
`.import` sidecars ARE committed; the `.import/` cache dir is
gitignored and regenerated by `import.sh`. `screenshots/` carries a
`.gdignore` so its PNGs are never imported. Gotcha: editing a
`.import` sidecar (e.g. `loop=false` on an ogg) does NOT trigger
reimport on its own - Godot keys reimports on the source file's
hash, so delete the matching `.import/<name>-*` cache files before
rescanning.

**Licensing**: the repo is PolyForm Noncommercial 1.0.0 (see
`LICENSE`) - **non-commercial only**. Every third-party asset must
therefore carry a license that permits non-commercial bundling:
public domain / CC0, CC BY / CC BY-SA, CC BY-NC*, "free for
non-profit" grants (e.g. the Nancy Stewart song), OFL fonts are all
fine. Record provenance for any new third-party asset under
`docs/assets/used/` including its license.

## Android signing

- `keystores/` is **gitignored** and lives at repo root.
- `export_presets.cfg` **is committed**, but all `keystore/*` fields
  stay empty - CI injects `ANDROID_KEYSTORE_BASE64` /
  `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD` secrets at export
  time (see `docs/technical/deploy_targets/android/ANDROID.MD`).
- `.github/workflows/export-all.yml` is the reusable export job
  shared by `build.yml` (PRs) and `release.yml` (main).

## Branching

`main` is the default branch and must not be committed or pushed to
directly - all work goes through feature branches and PRs, with
**squash merges only** into `main`. If the working tree is on
`main`, check out a new branch before committing; if it is already
on a feature branch, keep using it rather than creating a new one.
Commit and push often - just never directly on `main`.

## Commits

- Commit subject line: 60-70 chars, imperative.
- Wrap commit message body lines at 80 chars.
- Do not commit generated artifacts (`.import/`,
  `screenshots/local/`, `tools/lyric-timing/.venv/`).
- `export_presets.cfg` is committed - its `keystore/*` fields must
  stay empty; never commit Android signing credentials.

Commits made by Devin must use a per-commit identity so they are
distinguishable from the human maintainer's commits. Do **not** set
`user.name`/`user.email` in git config (global or local). Instead
pass the identity on the commit command itself:

```bash
git -c user.name="Devin" -c user.email="devin@cognition.ai" commit ...
```

Keep the `Co-Authored-By: Devin` trailer in the commit message as
an additional marker.

## Logs

Long-running or streamed command output (CI watches like
`gh run watch`, builds, test suites) should be redirected to a file
under `logs/` at the repo root so the user can tail it in their
editor while it runs. `logs/` is gitignored - it exists for
visibility only; never commit its contents.

## TODO.md

- When a TODO item is added, record the original user prompt
  verbatim alongside the item - the "why" is lost otherwise.
- Commit the TODO.md change immediately, as its own commit (or
  with the commit that spawns the work) - the item must survive
  even if the work never does.
- Clear the item (and its recorded prompt) out when the work is
  complete - TODO.md tracks open work only, not history.
