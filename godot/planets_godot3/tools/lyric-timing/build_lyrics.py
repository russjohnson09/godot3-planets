#!/usr/bin/env python3
"""Build the shipped timestamped-lyrics file for a song.

Reads tools/lyric-timing/in_our_solar_system.whisper.json (raw
faster-whisper output - see README.md: use the UNPROMPTED run),
splits each segment into its sung lines using the canonical line
structure below, fixes known mishearings, and writes
assets/audio/in_our_solar_system.lyrics.json.

Each output line keeps the word-level timings so the UI can do
line- or word-level karaoke highlighting.

    python build_lyrics.py
"""

import json
import re

WHISPER_JSON = "in_our_solar_system.whisper.json"
OUT_JSON = "../../assets/audio/in_our_solar_system.lyrics.json"

# Canonical sung lines, one inner list per whisper segment, in
# segment order. Text is what is actually sung (the transcription),
# with known mishearings corrected against the published lyrics -
# notably "fought" -> "thought".
SEGMENT_LINES = [
    ["Around and around the sun we go", "In our solar system"],
    ["Around and around the sun we go", "In our solar system"],
    ["Eight planets going round the sun",
     "Just count to eight and then you're done"],
    ["Count four plus four or six plus two",
     "It's an easy thing to do"],
    ["Around and around the sun we go", "In our solar system"],
    ["Around and around the sun we go", "In our solar system"],
    ["Mercury's closest to the sun",
     "Then Venus, then the Earth we're living on"],
    ["Then Mars and Jupiter, Saturn, Uranus",
     "Neptune's the very last one"],
    ["Around and around the sun we go", "In our solar system"],
    ["Around and around the sun we go", "In our solar system"],
    ["We all thought until recently", "That Pluto was a planet too"],
    ["Now scientists say it's just too small",
     "And its gravity will not do"],
    ["Around and around the sun we go", "In our solar system"],
    ["Around and around the sun we go", "In our solar system"],
    ["In our solar system"],
]


def tokens(text):
    """Lowercase word tokens, punctuation stripped."""
    return [re.sub(r"[^a-z']", "", w) for w in text.lower().split()]


def main():
    whisper = json.load(open(WHISPER_JSON))
    segments = whisper["segments"]
    assert len(segments) == len(SEGMENT_LINES), \
        "segment count %d != canonical %d" % (
            len(segments), len(SEGMENT_LINES))

    lines = []
    warnings = []
    for i, (seg, canon) in enumerate(zip(segments, SEGMENT_LINES)):
        words = seg["words"]
        pos = 0
        for line_text in canon:
            n = len(tokens(line_text))
            line_words = words[pos:pos + n]
            pos += n
            if not line_words:
                warnings.append("seg %d: no words left for '%s'"
                                % (i, line_text))
                continue
            heard = tokens(" ".join(w["w"] for w in line_words))
            want = tokens(line_text)
            if heard != want:
                warnings.append(
                    "seg %d: '%s' != heard '%s' - corrected" % (
                        i, line_text, " ".join(heard)))
                # Timings stay; the displayed word comes from the
                # canonical line, not the misheard token.
                canon_words = line_text.split()
                for j, word in enumerate(line_words):
                    word["w"] = canon_words[j]
            lines.append({
                "start": line_words[0]["start"],
                "end": line_words[-1]["end"],
                "text": line_text,
                "words": line_words,
            })
        if pos != len(words):
            warnings.append("seg %d: %d words unconsumed"
                            % (i, len(words) - pos))

    out = {
        "song": "in_our_solar_system.ogg",
        "duration": whisper["duration"],
        "lines": lines,
    }
    with open(OUT_JSON, "w") as f:
        json.dump(out, f, indent=1)
    print("wrote %s: %d lines" % (OUT_JSON, len(lines)))
    for w in warnings:
        print("WARN:", w)


if __name__ == "__main__":
    main()
