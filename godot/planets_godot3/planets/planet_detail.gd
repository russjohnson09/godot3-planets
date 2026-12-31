extends Control
## Detail screen for one planet: big disc, fact list, description and
## a "did you know" panel. "Listen" plays the planet's pregenerated
## narration clip (tools/tts/, assets/audio/tts/<id>.ogg). main.gd
## calls setup() after instancing.

signal back_requested
signal narration_state_changed(playing)

const Planets = preload("res://data/planets.gd")
const FactRow = preload("res://planets/fact_row.tscn")

onready var _listen_button = $Margin/VBox/TopBar/ListenButton


func _ready() -> void:
	$Margin/VBox/TopBar/BackButton.connect("pressed", self, "_on_back_pressed")
	_listen_button.connect("pressed", self, "_on_listen_pressed")
	$Narrator.connect("finished", self, "_on_narration_finished")


func setup(planet: Dictionary) -> void:
	$Margin/VBox/TopBar/Title.text = planet["name"]
	$Margin/VBox/Scroll/Content/DiscCenter/Disc.texture = load(
		Planets.texture_path(planet)
	)
	var facts = $Margin/VBox/Scroll/Content/FactList
	_add_fact(facts, "Order from the Sun", Planets.ordinal(planet["order"]))
	_add_fact(facts, "Diameter", "%s km" % _with_commas(planet["diameter_km"]))
	_add_fact(facts, "Distance from the Sun", "%.2f AU" % planet["distance_au"])
	_add_fact(facts, "Day length", planet["day_label"])
	_add_fact(facts, "Year length", planet["year_label"])
	_add_fact(facts, "Moons", str(planet["moons"]))
	$Margin/VBox/Scroll/Content/Description.text = planet["description"]
	$Margin/VBox/Scroll/Content/FactPanel/FactMargin/Fact.text = \
		"Did you know? " + planet["fact"]
	var clip_path = "res://assets/audio/tts/%s.ogg" % planet["id"]
	if ResourceLoader.exists(clip_path):
		$Narrator.stream = load(clip_path)
	else:
		_listen_button.hide()


func _on_listen_pressed() -> void:
	if $Narrator.playing:
		_stop_narration()
	else:
		$Narrator.play()
		_listen_button.text = "Stop"
		emit_signal("narration_state_changed", true)


func _on_narration_finished() -> void:
	_stop_narration()


func _stop_narration() -> void:
	$Narrator.stop()
	_listen_button.text = "Listen"
	emit_signal("narration_state_changed", false)


func _add_fact(facts: VBoxContainer, key: String, value: String) -> void:
	var row = FactRow.instance()
	row.get_node("Key").text = key
	row.get_node("Value").text = value
	facts.add_child(row)


func _on_back_pressed() -> void:
	emit_signal("back_requested")


# 12742 -> "12,742"
func _with_commas(number: int) -> String:
	var digits = str(number)
	var out = ""
	var count = 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out
