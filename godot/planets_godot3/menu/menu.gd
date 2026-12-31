extends Control
## Menu screen: the app's home. One option for now - play the
## planet song, with its lyric lines shown while it plays. main.gd
## owns navigation; this screen only emits signals.

signal song_state_changed(playing)

const Version = preload("res://data/version.gd")
const Lyrics = preload("res://data/lyrics.gd")

const LYRICS_FILE = "res://assets/audio/in_our_solar_system.lyrics.json"

var _lines = []
var _shown_lyric = -2

onready var _song_button = $Margin/VBox/SongButton
onready var _line_current = $Margin/VBox/Lyrics/LineCurrent
onready var _line_next = $Margin/VBox/Lyrics/LineNext


func _ready() -> void:
	_song_button.connect("pressed", self, "_on_song_pressed")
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
	var key = idx * 1000 + next_idx
	if key == _shown_lyric:
		return
	_shown_lyric = key
	_line_current.text = _lines[idx]["text"] if idx >= 0 else ""
	_line_next.text = _lines[next_idx]["text"] if next_idx < _lines.size() else ""
