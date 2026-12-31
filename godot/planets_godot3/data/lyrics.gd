extends Reference
## Timestamped lyric lines for a bundled song.
##
## Source file: a JSON sidecar next to the audio asset
## (assets/audio/<song>.lyrics.json), produced by
## tools/lyric-timing/build_lyrics.py from the faster-whisper
## transcription - see tools/lyric-timing/README.md. Shape:
##   {"song": "<file>", "duration": <s>,
##    "lines": [{"start": <s>, "end": <s>, "text": "...",
##               "words": [{"w": "..", "start": <s>, "end": <s>}]}]}


static func load_lines(path: String) -> Array:
	var file = File.new()
	if file.open(path, File.READ) != OK:
		return []
	var parsed = JSON.parse(file.get_as_text())
	file.close()
	if parsed.error != OK or not parsed.result is Dictionary:
		return []
	return parsed.result.get("lines", [])


## Index of the line sung at `pos` seconds, or -1 while no line is
## active (intro, gap between lines, after the last one).
static func line_index_at(lines: Array, pos: float) -> int:
	for i in range(lines.size()):
		var line = lines[i]
		if pos >= line.get("start", 0.0) and pos < line.get("end", 0.0):
			return i
	return -1


## Index of the first line not yet started at `pos` (the "up next"
## line), or lines.size() when none remains.
static func next_line_index(lines: Array, pos: float) -> int:
	for i in range(lines.size()):
		if lines[i].get("start", 0.0) > pos:
			return i
	return lines.size()


## Celestial bodies the lyrics can name, mapped to the texture id
## (assets/planets/<id>.png). Keys are the cleaned sung words -
## _clean strips punctuation and possessives ("Mercury's" ->
## "mercury"), which is why every chorus line hits "sun".
const BODY_WORDS = {
	"sun": "sun",
	"mercury": "mercury",
	"venus": "venus",
	"earth": "earth",
	"mars": "mars",
	"jupiter": "jupiter",
	"saturn": "saturn",
	"uranus": "uranus",
	"neptune": "neptune",
	"pluto": "pluto",
}


## Id of the body most recently NAMED at `pos` seconds (sticky
## across lines: the last-named body stays up until the next is
## sung). "" before any body word / when lines is empty.
static func body_at(lines: Array, pos: float) -> String:
	var body = ""
	var body_start = -1.0
	for line in lines:
		if line.get("start", 0.0) > pos:
			break
		for word in line.get("words", []):
			var key = _clean(word.get("w", ""))
			if BODY_WORDS.has(key) \
					and word.get("start", 0.0) <= pos \
					and word.get("start", 0.0) > body_start:
				body_start = word.get("start", 0.0)
				body = BODY_WORDS[key]
	return body


## Normalize a sung word for BODY_WORDS lookup: drop everything
## from the first apostrophe on ("Mercury's" -> "mercury",
## "we're" -> "we"), then keep a-z only.
static func _clean(word: String) -> String:
	var out = ""
	for i in range(word.split("'")[0].length()):
		var c = word[i].to_lower()
		if c >= "a" and c <= "z":
			out += c
	return out
