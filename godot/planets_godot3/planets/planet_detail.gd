extends Control
## Detail screen for one planet: big disc, fact list, description and
## a "did you know" panel. main.gd calls setup() after instancing.

signal back_requested

const Planets = preload("res://data/planets.gd")
const FactRow = preload("res://planets/fact_row.tscn")


func _ready() -> void:
	$Margin/VBox/TopBar/BackButton.connect("pressed", self, "_on_back_pressed")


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
