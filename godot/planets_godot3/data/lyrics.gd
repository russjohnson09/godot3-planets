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
