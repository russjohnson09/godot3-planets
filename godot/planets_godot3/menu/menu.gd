extends Control
## Menu screen: the app's home - play the planet song (lyric lines
## shown while it plays) or go to the planet list. main.gd owns
## navigation; this screen only emits signals.

signal song_state_changed(playing)
signal planets_requested

const Version = preload("res://data/version.gd")
const Lyrics = preload("res://data/lyrics.gd")

const LYRICS_FILE = "res://assets/audio/in_our_solar_system.lyrics.json"

## Body textures for the karaoke display, keyed by the ids in
## Lyrics.BODY_WORDS. "sun" doubles as the idle image.
const BODY_TEXTURES = {
	"sun": preload("res://assets/planets/sun.png"),
	"mercury": preload("res://assets/planets/mercury.png"),
	"venus": preload("res://assets/planets/venus.png"),
	"earth": preload("res://assets/planets/earth.png"),
	"mars": preload("res://assets/planets/mars.png"),
	"jupiter": preload("res://assets/planets/jupiter.png"),
	"saturn": preload("res://assets/planets/saturn.png"),
	"uranus": preload("res://assets/planets/uranus.png"),
	"neptune": preload("res://assets/planets/neptune.png"),
	"pluto": preload("res://assets/planets/pluto.png"),
}

var _lines = []
var _shown_lyric = -2
var _shown_body = "sun"

onready var _song_button = $Margin/VBox/SongButton
onready var _body = $Margin/VBox/Body
onready var _line_current = $Margin/VBox/Lyrics/LineCurrent
onready var _line_next = $Margin/VBox/Lyrics/LineNext


func _ready() -> void:
	_song_button.connect("pressed", self, "_on_song_pressed")
	$Margin/VBox/PlanetsButton.connect(
		"pressed", self, "_on_planets_pressed")
	$SongPlayer.connect("finished", self, "_on_song_finished")
	$Margin/VBox/Footer/Version.text = Version.text()
	_lines = Lyrics.load_lines(LYRICS_FILE)


func _process(_delta: float) -> void:
	if $SongPlayer.playing:
		_update_lyrics($SongPlayer.get_playback_position())


func _on_song_pressed() -> void:
	if $SongPlayer.playing:
		_stop_song()
	else:
		$SongPlayer.play()
		_song_button.text = "Stop the Song"
		emit_signal("song_state_changed", true)


func _on_song_finished() -> void:
	_stop_song()


func _on_planets_pressed() -> void:
	emit_signal("planets_requested")


func _stop_song() -> void:
	$SongPlayer.stop()
	_song_button.text = "Play the Planet Song"
	_update_lyrics(-1.0)
	emit_signal("song_state_changed", false)


## Lyric display for playback position `pos` (seconds): the sung
## line goes in the big label, the upcoming line is previewed
## dimmed. pos < 0 clears both (stopped state). The capture tool
## calls this directly with a fixed time - playback position under
## the Dummy audio driver does not advance.
func _update_lyrics(pos: float) -> void:
	var stopped = pos < 0.0
	var idx = -1 if stopped else Lyrics.line_index_at(_lines, pos)
	var next_idx = _lines.size() if stopped else (
		idx + 1 if idx >= 0 else Lyrics.next_line_index(_lines, pos))
	# Dedupe key covers both labels: idx alone cannot tell "stopped"
	# (idx=-1, no next) apart from "before the first line" (idx=-1,
	# next=0).
	# The body update runs before the label dedup early-return: a
	# single line can name several bodies ("Then Mars and Jupiter,
	# Saturn, Uranus") and the mid-line swap is invisible to `key`.
	# The last body named is what the screen shows (sticky across
	# lines); stopped falls back to the sun.
	var body = "sun" if stopped else Lyrics.body_at(_lines, pos)
	if body.empty():
		body = "sun"
	if body != _shown_body:
		_shown_body = body
		_body.texture = BODY_TEXTURES[body]
	var key = idx * 1000 + next_idx
	if key == _shown_lyric:
		return
	_shown_lyric = key
	_line_current.text = _lines[idx]["text"] if idx >= 0 else ""
	_line_next.text = _lines[next_idx]["text"] if next_idx < _lines.size() else ""
