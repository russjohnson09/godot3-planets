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
# Tool paths come from env vars (set by Dockerfile.tts) with
# Windows-local defaults. The `godot` on PATH is a .cmd shim Python
# cannot exec; GODOT3 names the real binary (same as test.sh).
GODOT = os.environ.get(
    "GODOT3",
    r"C:\Godot_v3.6-stable_win64.exe\Godot_v3.6-stable_win64.exe")
PIPER = os.environ.get(
    "PIPER", str(HERE / "piper_bin" / "piper" / "piper.exe"))
VOICE = os.environ.get(
    "TTS_VOICE", str(HERE / "en_US-lessac-medium.onnx"))

# Engine select: TTS_ENGINE forces "kokoro" or "piper"; unset it
# auto-detects - kokoro when its package + model files exist,
# piper otherwise (the lightest setup that works wins).
KOKORO_MODEL = os.environ.get(
    "KOKORO_MODEL", str(HERE / "kokoro-v1.0.onnx"))
KOKORO_VOICES = os.environ.get(
    "KOKORO_VOICES", str(HERE / "voices-v1.0.bin"))
KOKORO_VOICE = os.environ.get("KOKORO_VOICE", "jf_nezumi")

# Optional post-FX on the rendered wav, applied in the ffmpeg stage
# (TTS_FX=name selects, "none" disables).
FX_CHAINS = {
    # Telephone line: 300-3400Hz band-pass, 8kHz, gentle compand,
    # dynaudnorm to level out dips across the clip, loudnorm for a
    # consistent absolute loudness (-14 LUFS speech target).
    "phone_soft": (
        "highpass=f=300,lowpass=f=3400,aresample=8000,"
        "compand=attacks=0.5:decays=1:"
        "points=-80/-80|-50/-30|-25/-18|0/-8:soft-knee=12,"
        "dynaudnorm=f=75:g=31:p=0.9,"
        "loudnorm=I=-14:LRA=7:TP=-1.5"),
}
TTS_FX = os.environ.get("TTS_FX", "phone_soft")


def detect_engine():
    forced = os.environ.get("TTS_ENGINE")
    if forced:
        return forced
    try:
        import kokoro_onnx  # noqa: F401
        if Path(KOKORO_MODEL).is_file() and Path(KOKORO_VOICES).is_file():
            return "kokoro"
    except ImportError:
        pass
    return "piper"


ENGINE = detect_engine()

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


def synthesize_piper(text, wav):
    subprocess.run(
        [PIPER, "-m", VOICE, "-f", str(wav)],
        input=text, text=True, check=True)


def make_synthesize():
    if ENGINE == "piper":
        return synthesize_piper
    if ENGINE == "kokoro":
        # Imported lazily so piper-only runs need no extra packages.
        from kokoro_onnx import Kokoro
        import soundfile as sf
        kokoro = Kokoro(KOKORO_MODEL, KOKORO_VOICES)

        def synthesize_kokoro(text, wav):
            samples, rate = kokoro.create(
                text, voice=KOKORO_VOICE, speed=1.0, lang="en-us")
            sf.write(str(wav), samples, rate)

        return synthesize_kokoro
    raise SystemExit(f"unknown TTS_ENGINE {ENGINE!r} (piper|kokoro)")


def main():
    dump = subprocess.run(
        [GODOT, "--path", str(GODOT_DIR),
         "-s", "res://tools/tts/dump_planets.gd",
         "--audio-driver", "Dummy"],
        capture_output=True, text=True, check=True).stdout
    planets = json.loads(dump.strip().splitlines()[-1])
    synthesize = make_synthesize()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for planet in planets:
        text = spoken_text(planet)
        wav = OUT_DIR / f"{planet['id']}.wav"
        ogg = OUT_DIR / f"{planet['id']}.ogg"
        synthesize(text, wav)
        cmd = ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav)]
        if TTS_FX and TTS_FX != "none":
            cmd += ["-af", FX_CHAINS[TTS_FX]]
        cmd += ["-c:a", "libvorbis", "-q:a", "4", str(ogg)]
        subprocess.run(cmd, check=True)
        wav.unlink()
        print(f"wrote {ogg.relative_to(GODOT_DIR)}: {text[:60]}...")


if __name__ == "__main__":
    main()
