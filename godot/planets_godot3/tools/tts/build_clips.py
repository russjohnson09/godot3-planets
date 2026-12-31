#!/usr/bin/env python3
"""Generate spoken narration clips per planet with Piper.

Planet data comes from Godot itself (tools/tts/dump_planets.gd) so
planets.gd stays the single source of truth. One clip per planet,
spoken-form text (ordinal from the Sun, diameter, day/year, moons,
did-you-know) -> assets/audio/tts/<id>.ogg.

Prereqs: piper.exe + voice model in this dir (see README),
ffmpeg on PATH, godot on PATH.

Run: python tools/tts/build_clips.py   (from godot/planets_godot3)
"""
import json
import os
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
GODOT_DIR = HERE.parents[1]
OUT_DIR = GODOT_DIR / "assets" / "audio" / "tts"
PIPER = HERE / "piper_bin" / "piper" / "piper.exe"
VOICE = HERE / "en_US-lessac-medium.onnx"
# The `godot` on PATH is a .cmd shim Python cannot exec; GODOT3
# names the real binary (same convention as test.sh).
GODOT = os.environ.get(
    "GODOT3",
    r"C:\Godot_v3.6-stable_win64.exe\Godot_v3.6-stable_win64.exe")

# TTS-only respellings for words the voice mispronounces. Applied to
# the composed spoken text only - data/planets.gd and the on-screen
# text keep the real spelling.
PRONUNCIATIONS = [
    # "hot enough to melt lead" (venus) - piper reads it "leed"
    (re.compile(r"\blead\b"), "led"),
]

ORDINALS = {
    1: "first", 2: "second", 3: "third", 4: "fourth",
    5: "fifth", 6: "sixth", 7: "seventh", 8: "eighth",
}


def spoken_text(planet):
    moons = {
        0: "It has no moons.",
        1: "It has one moon.",
    }.get(planet["moons"], f"It has {planet['moons']} moons.")
    # " - " is a written dash; for speech it becomes a pause.
    fact = planet["fact"].replace(" - ", ". ")
    text = (
        f"{planet['name']}, {planet['tagline']}. "
        f"{planet['description']} "
        f"{planet['name']} is the {ORDINALS[planet['order']]} planet "
        f"from the Sun. Its diameter is "
        f"{planet['diameter_km']:,} kilometers. "
        f"A day there lasts {planet['day_label']}. "
        f"A year lasts {planet['year_label']}. "
        f"{moons} Did you know? {fact}"
    )
    for pattern, replacement in PRONUNCIATIONS:
        text = pattern.sub(replacement, text)
    return text


def main():
    dump = subprocess.run(
        [GODOT, "--path", str(GODOT_DIR),
         "-s", "res://tools/tts/dump_planets.gd",
         "--audio-driver", "Dummy"],
        capture_output=True, text=True, check=True).stdout
    planets = json.loads(dump.strip().splitlines()[-1])
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for planet in planets:
        text = spoken_text(planet)
        wav = OUT_DIR / f"{planet['id']}.wav"
        ogg = OUT_DIR / f"{planet['id']}.ogg"
        subprocess.run(
            [str(PIPER), "-m", str(VOICE), "-f", str(wav)],
            input=text, text=True, check=True)
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
             "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
        wav.unlink()
        print(f"wrote {ogg.relative_to(GODOT_DIR)}: {text[:60]}...")


if __name__ == "__main__":
    main()
