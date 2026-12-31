extends Button
## One row in the planet list: disc thumbnail + order, name, tagline.
## The list connects the row's own pressed signal to the planet index.

const Planets = preload("res://data/planets.gd")


func setup(planet: Dictionary) -> void:
	$Margin/HBox/Disc.texture = load(Planets.texture_path(planet))
	$Margin/HBox/Labels/Order.text = "%s from the Sun" % Planets.ordinal(planet["order"])
	$Margin/HBox/Labels/Name.text = planet["name"]
	$Margin/HBox/Labels/Tagline.text = planet["tagline"]
