extends Control
## Scrollable list of the eight planets, plus the quiz entry point.
## main.gd owns navigation; this screen only emits signals.

signal planet_selected(index)
signal quiz_requested
signal song_state_changed(playing)
signal back_requested

const Planets = preload("res://data/planets.gd")
const PlanetRow = preload("res://planets/planet_row.tscn")
const Version = preload("res://data/version.gd")


func _ready() -> void:
	var rows = $Margin/VBox/Scroll/Rows
	for i in range(Planets.count()):
		var row = PlanetRow.instance()
		row.setup(Planets.get_planet(i))
		row.connect("pressed", self, "_on_row_pressed", [i])
		rows.add_child(row)
	$Margin/VBox/TopBar/QuizButton.connect("pressed", self, "_on_quiz_pressed")
	$Margin/VBox/TopBar/BackButton.connect("pressed", self, "_on_back_pressed")
	$Margin/VBox/Footer/SongButton.connect("pressed", self, "_on_song_pressed")
	$SongPlayer.connect("finished", self, "_on_song_finished")
	$Margin/VBox/Footer/Version.text = Version.text()


func _on_row_pressed(index: int) -> void:
	emit_signal("planet_selected", index)


func _on_quiz_pressed() -> void:
	emit_signal("quiz_requested")


func _on_back_pressed() -> void:
	emit_signal("back_requested")


func _on_song_pressed() -> void:
	if $SongPlayer.playing:
		_stop_song()
	else:
		$SongPlayer.play()
		$Margin/VBox/Footer/SongButton.text = "Stop the Song"
		emit_signal("song_state_changed", true)


func _on_song_finished() -> void:
	_stop_song()


func _stop_song() -> void:
	$SongPlayer.stop()
	$Margin/VBox/Footer/SongButton.text = "Play the Planet Song"
	emit_signal("song_state_changed", false)
