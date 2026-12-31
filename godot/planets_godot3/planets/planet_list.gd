extends Control
## Scrollable list of the eight planets, plus the quiz entry point.
## main.gd owns navigation; this screen only emits signals.

signal planet_selected(index)
signal quiz_requested

const Planets = preload("res://data/planets.gd")
const PlanetRow = preload("res://planets/planet_row.tscn")


func _ready() -> void:
	var rows = $Margin/VBox/Scroll/Rows
	for i in range(Planets.count()):
		var row = PlanetRow.instance()
		row.setup(Planets.get_planet(i))
		row.connect("pressed", self, "_on_row_pressed", [i])
		rows.add_child(row)
	$Margin/VBox/TopBar/QuizButton.connect("pressed", self, "_on_quiz_pressed")
	$Margin/VBox/Footer.text = _version_text()


func _on_row_pressed(index: int) -> void:
	emit_signal("planet_selected", index)


func _on_quiz_pressed() -> void:
	emit_signal("quiz_requested")


func _version_text() -> String:
	var version = _read_text_file("res://version.txt", "dev")
	var release_date = _read_text_file("res://release_date.txt", "dev")
	if release_date == "dev":
		return "v%s" % version
	return "v%s (%s)" % [version, release_date]


func _read_text_file(path: String, fallback: String) -> String:
	var file = File.new()
	if not file.file_exists(path):
		return fallback
	file.open(path, File.READ)
	var text = file.get_as_text().strip_edges()
	file.close()
	if text.empty():
		return fallback
	return text
