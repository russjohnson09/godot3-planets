# Asset provenance

This project is **non-commercial only** (PolyForm Noncommercial
1.0.0 - see `LICENSE`). Every bundled third-party asset must carry a
license that permits non-commercial use: public domain / CC0, CC BY,
CC BY-NC*, free-for-nonprofit grants, OFL (fonts), etc. Assets
marked **NC-only** below may NOT be reused in a commercial fork.

| Asset | Source | License |
|---|---|---|
| `godot/planets_godot3/assets/planets/{mercury,venus,earth,mars,jupiter,saturn,uranus,neptune,sun}.png` | Solar System Scope 2k equirectangular surface maps (NASA-based true color), sphere-projected to discs by `scripts/render-planet-discs.py` (raw maps in `assets_raw/`) | CC BY 4.0 - credit: Solar System Scope (solarsystemscope.com/textures) |
| `godot/planets_godot3/assets/planets/pluto.png` | NASA New Horizons Pluto global color mosaic (5926x2963 equirectangular, via Wikimedia Commons `Pluto_color_mapmosaic.jpg`), same disc render | Public domain (NASA/JHUAPL/SwRI) |
| `godot/planets_godot3/assets/backgrounds/space.png` | Same script - 1080x2400 starfield + faint nebula washes, the app backdrop | Project-generated |
| `godot/planets_godot3/assets/icons/*.png` | Same script - Saturn art over a generated starfield | Project-generated |
| `godot/planets_godot3/assets/fonts/Lato-*.ttf` | google/fonts repo (`ofl/lato/`), copied from godot3-solitaire | SIL OFL 1.1 (`OFL.txt` alongside) |
| `godot/planets_godot3/assets/fonts/Orbitron-*.ttf` | Orbitron by Matt McInerney (The League of Movable Type), via cdn.jsdelivr.net/fontsource/fonts/orbitron | SIL OFL 1.1 (`OFL.txt` alongside) |
| `godot/planets_godot3/assets/audio/holst_neptune.ogg` | Holst, The Planets Op. 32 - "Neptune, the Mystic"; U.S. Air Force Heritage of America Band (1998), via archive.org/details/Holst-ThePlanets | Public domain (composition PD; performance is a U.S. federal government work) |
| `godot/planets_godot3/assets/audio/hi_ho_to_space_we_go.ogg` | Nancy Stewart, "Hi Ho, To Space We Go" (Sing a Song of Science), via nancymusic.com/SOM/2019 | **NC-only**: "downloaded for free and used for any purpose that is not for profit"; lyrics (c) 2019 Nancy Stewart |
| `godot/planets_godot3/assets/audio/in_our_solar_system.ogg` | Nancy Stewart, "In Our Solar System" (2006; names all eight planets), via nancymusic.com/songs/in-our-solar-system (`Solar.mp3` -> ogg) | **NC-only**: "Free for any non-profit use. Please credit Nancy Stewart and link to nancymusic.com"; lyrics (c) 2006 Nancy Stewart |
| `godot/planets_godot3/assets/audio/in_our_solar_system.lyrics.json` | Derived asset: faster-whisper word timings on the recording, canonical lyric text snapped on (tools/lyric-timing/) | Derived from the NC-only recording above |
| `godot/planets_godot3/assets/audio/narration/starland_*.ogg` | LibriVox, "Stories of Starland" by Mary Proctor (1898 text), read by volunteers 2018; chapters 02 (planet overview), 04 (Mars + asteroids), 05 (Jupiter), 06 (Saturn/Uranus/Neptune); via archive.org/details/storiesofstarland_1808_librivox | Public domain (LibriVox dedicates all recordings to the public domain; source text PD) |

Third-party audio is listed above; see `assets/audio/README.md`
for details.
