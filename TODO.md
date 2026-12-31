# TODO

Audio additions + visual-diff pipeline for Planet Learner. Working
file - remove when done. Provenance for every third-party asset goes
in docs/assets/used/ASSETS.MD (AGENTS.md rule).

## 0. Non-commercial licensing - DONE

- [x] LICENSE added: PolyForm Noncommercial 1.0.0 + Required Notice
      (Copyright 2026 russjohnson09)
- [x] README.md: NON-COMMERCIAL banner at the very top + License
      section
- [x] AGENTS.md: assets must permit non-commercial bundling;
      docs/assets/used/ASSETS.MD: same policy + NC-only flagging

## 1. Background music: Holst "Neptune, the Mystic" - DONE

USAF Heritage of America Band recording (1998) - public domain.
~5.3 MB (5,503,051 B imported .oggstr).

- [x] assets/audio/holst_neptune.ogg + .import (loop=true)
- [x] "Music" AudioStreamPlayer in main.tscn (Music bus, autoplay,
      -12 dB) + default_bus_layout.tres
- [x] launcher test checks + provenance docs

## 2. Children's planet song - DONE (unblocked by NC license)

Two Nancy Stewart songs bundled (both "free for non-profit use"):

- [x] TITLE SONG: "In Our Solar System" (2006) - names all eight
      planets + a Pluto-reclassification verse. mp3 -> ogg
      (1.62 MB, 2:04), .import loop=false. Wired to the Menu home
      screen's SongPlayer - "Play the Planet Song" button.
- [x] "Hi Ho, To Space We Go" (2019) stays bundled (1.18 MB ogg,
      loop=false) - still wired to the dormant planet_list screen's
      song button.
- [x] song_state_changed signal -> main.gd pauses Music while a song
      plays; _swap always restores
- [x] launcher test: stream + play/stop + music pause/resume checks
- [x] provenance: assets/audio/README.md + ASSETS.MD

## 2b. Timestamped lyrics - IN PROGRESS (tooling in tools/lyric-timing/)

Goal: per-line (ideally per-word) timings for karaoke-style display.

- [x] Forced alignment via aeneas + espeak-ng: set up under uv
      (Python 3.11 venv, numpy<2 + setuptools<60 + AENEAS_WITH_*=False;
      bin/espeak.exe shim + ESPEAK_DATA_PATH). RAN but the sync map
      is broken: the recording's real structure (alternating chorus)
      differs from the published lyric sheet -> tail lines collapsed.
- [x] ASR backup: faster-whisper installed (py3.13 user env); PyAV>=19
      broke its decoder -> bypassed via ffmpeg f32le decode + numpy.
      `base` model transcribed the song cleanly: 15 segments,
      word-level times -> in_our_solar_system.whisper.json.
- [x] Lyrics-assisted transcription tested (README has details):
      initial_prompt fixed the one mishearing but merged segments +
      hallucinated on the instrumental tail; vad_filter broke sung
      audio entirely. Plan: use the UNPROMPTED run's timings, snap
      text to canonical lyrics post-hoc.
- [x] Curated shipped lyrics file: build_lyrics.py maps canonical
      sung lines onto the UNPROMPTED whisper word timings ->
      assets/audio/in_our_solar_system.lyrics.json (29 lines, word
      times kept; "fought" -> "thought" corrected)
- [x] Karaoke display on Menu: Lyrics VBox (current line bold-40,
      next line dimmed-18); menu.gd _process drives it from
      SongPlayer.get_playback_position; dedupe key covers both
      labels; clears on stop
- [x] Capture shot 02-menu-song.png seeks the player to 50s for a
      real mid-song lyric frame
- [ ] Same treatment for hi_ho_to_space_we_go.ogg (optional)
- [ ] Optional: word-level highlighting (per-word times are already
      in the shipped JSON) or aeneas cross-validation pass
- [x] docs: tools/lyric-timing/README.md written (models, how they
      work, links)

## 2c. Space-theme look & feel - DONE

Original prompt: "look for a some better fonts and a background
that is spacey. Also for the song display the sun and planets as
they are mentioned. Look up free to use assets for this as well."

- [x] Orbitron (SIL OFL 1.1) for the Menu title + current lyric
      line (fonts/orbitron_bold_40.tres); Lato stays for body text
- [x] Space backdrop: generated assets/backgrounds/space.png
      (1080x2400 starfield + faint nebula washes, Pillow pipeline) -
      TextureRect behind Margin in main.tscn covers every screen.
      CC0 alternatives researched (OpenGameArt Screaming Brain
      pack, Rawdanitsu starfields, NASA imagery) - generated keeps
      it deterministic + style-consistent
- [x] Karaoke body display: Lyrics.body_at() maps sung body words
      (possessives stripped) to textures; menu shows the last-named
      body (sticky, swaps mid-line), sun at idle; sun.png +
      pluto.png generated in the Pillow pipeline
- [x] Menu -> planet list -> menu navigation buttons
- [x] Song loop bug FIXED: .import sidecars had loop=false but the
      cached .oggstr was stale (Godot reimports on source-hash, not
      sidecar edits - documented in AGENTS.md)

## 2d. TTS for planet text - DECIDED: pregenerated clips

Original prompts: "are there any free to use speech synthesis
tools I could use for reading text aloud on hover over" /
"either on the phone or pregenerated. pregenerated I feel like
would be best."

Decision: pre-generate audio clips offline (every app text is
static - facts, did-you-knows, quiz bank) and bundle oggs; no
runtime TTS engine. On Android there is no hover - trigger on
tap/long-press instead.

- [x] Tooling: Piper (rhasspy/piper, MIT, local ONNX neural TTS)
      in tools/tts/ - Windows binary + en_US-lessac-medium voice
      (~100MB, gitignored like other downloaded tools; README has
      the download steps). RTF ~0.06 - full regen in seconds
- [x] Pregenerate clips: dump_planets.gd dumps planets.gd to JSON
      (single source of truth); build_clips.py renders each planet's
      spoken profile -> assets/audio/tts/<id>.ogg (8 clips, ~26s
      each, loop=false sidecars)
- [x] Wire playback: "Listen" button on planet_detail plays the
      clip via a Narrator AudioStreamPlayer; narration_state_changed
      ducks Music like the songs do; button hides if a clip is
      missing. On Android "hover" = tap.
- [ ] Optional: quiz question clips (same pipeline, more text)
- [x] Kokoro engine evaluation - Original prompt: "try kokoro"
      (asked after comparing piper voices). Kokoro-82M (Apache-2.0)
      wired into build_clips.py as TTS_ENGINE=kokoro (54 voices,
      KOKORO_VOICE, default af_heart); Dockerfile.tts carries both
      engines. DECIDED: kokoro, voice jf_nezumi (Japanese F) with a
      soft phone-line FX chain (TTS_FX=phone_soft) - picked from
      tools/tts/samples/ A/B clips.
- [ ] Alternative if clips need dynamic text later: godot-tts
      GDNative plugin (MIT) wrapping platform TTS

## 2e. Animated planet sprite sheets - research + integrate

Original prompt: "if you can find any animated sprite sheets for
planets that would be good as well"

OpenGameArt has several CC0 animated planet sprite sheets
(e.g. rotating planets by "ParityError"/rawdanitsu-style packs).
Scope: replace or augment the static 256px textures - rotate in the
list rows / detail disc / karaoke planet display. Pick a pack whose
style matches the generated discs, or generate rotation frames in
the Pillow pipeline. NC-compatible licenses only (CC0/CC-BY fine).

## 3. Narration about the planets - ASSETS ACQUIRED, needs scope pick

Original prompt: "If you can find any narration about the planets
that is free to use that would be good to have as well."

LibriVox "Stories of Starland" by Mary Proctor
(archive.org/details/storiesofstarland_1808_librivox) - written FOR
children, public domain recordings. Downloaded as ogg Vorbis into
`assets/audio/narration/` (loop=false sidecars, ~25 MB total):

- starland_02 "The Family of Giant Sun" (11:28) - planets overview
- starland_04 "The Planet Mars and the Baby Planets" (11:11)
- starland_05 "The Story of Jupiter and His Moons" (14:14)
- starland_06 "The Giant Planets" - Saturn/Uranus/Neptune (8:47)

Not 1:1 per planet - pick: one overview clip on the list screen, or
rework detail screens to play the matching chapter where coverage
exists (Mercury/Venus/Earth have no dedicated chapter). Wikimedia
Spoken Wikipedia (CC BY-SA) is the alternative but English coverage
is incomplete (only Uranus).

## 4. Screenshot pipeline (ported from godot3-solitaire) - DONE locally

- [x] tools/capture_screenshots.tscn + .gd - 6 shots: menu, list,
      Saturn detail, seeded quiz, answered state, result panel
- [x] tools/image_diff.gd (tolerant pixel diff; `:=` stripped per
      house rules)
- [x] screenshots/.gdignore; screenshots/local/ gitignored
- [x] scripts/capture-screenshots.sh + capture-screenshots-docker.sh
- [x] Dockerfile.visual + .github/workflows/visual.yml (no Rust)
- [x] export_presets.cfg excludes tools/ + screenshots/
- [x] Single target = reference phone, portrait: Moto G Stylus 5G
      (2024), real canvas 1080x2400 + PLANETS_SAFE_INSETS=0,105,0,60
      (camera cutout top ~105px, gesture bar bottom ~60px). Window
      runs at PLANETS_SCREENSHOT_SCALE=0.5 (540x1200) since no
      monitor is 2400px tall; viewport stretch keeps PNGs at full
      1080x2400. Verified --local: all 6 real PNGs.
- [x] Device preview on desktop: PLANETS_WINDOW=phone /
      scripts/run-at-size.sh + PLANETS_SAFE_INSETS env override in
      main.gd (ported from solitaire's KLONDIKE_* mechanism)
- [x] Docs: ANDROID.MD "Reference device" section, AGENTS.md,
      README.md
- [ ] Generate committed baselines: needs Docker
      (scripts/capture-screenshots-docker.sh) or the
      update-snapshots workflow_dispatch - native GPU output is not
      byte-stable
- [ ] capture_screenshots.gd should exercise the new SongButton
      state (shot of the list while the song plays) - optional

## Layout bugs found by the screenshots - FIXED

Root cause: every screen's inner MarginContainer used positive
margin_right/margin_bottom - but Godot margins are edge OFFSETS,
so +20/+16 EXPANDED each container 20px/16px past the right/bottom
screen edge (probe: Menu/Margin rect (20,16,540,960) on a 540x960
viewport). Fixed by negating right/bottom margins in menu,
planet_list, planet_detail (+ its inner 14/10 panel), quiz,
planet_row.

- [x] Regression test: `_on_screen` walks the tree asserting every
      Control's global rect stays inside the viewport (skips
      ScrollContainer subtrees) - FAILED before the fix, passes now.
      `_margins_fit` (child-inside-container check) kept too.
- [x] Capture shot 02-menu-song.png now seeks to 52s -> the
      LONGEST lyric line ("Then Venus, then the Earth we're living
      on") as the worst-case for lyric overflow
- [x] Verified visually: longest lyric + all fact values + footer
      fully inside the canvas
