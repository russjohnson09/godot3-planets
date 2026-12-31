extends SceneTree
## Headless checks for res://data/planets.gd.
## Run:
##   godot3 --path godot/planets_godot3 \
##     -s res://tests/test_planet_data.gd --audio-driver Dummy

const Planets = preload("res://data/planets.gd")

var failures = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok - ", label)
	else:
		failures += 1
		print("FAIL - ", label)


func _run() -> void:
	var required = [
		"id", "name", "order", "tagline", "diameter_km", "distance_au",
		"day_length", "day_label", "year_label", "moons", "description",
		"fact",
	]

	_check(Planets.count() == 8, "eight planets")

	var seen_orders = []
	var seen_ids = []
	for i in range(Planets.count()):
		var p = Planets.get_planet(i)
		for key in required:
			_check(p.has(key), "%s has key %s" % [p.get("name", "?"), key])
		_check(p["order"] == i + 1,
			"%s is %s from the Sun" % [p["name"], Planets.ordinal(i + 1)])
		_check(not seen_ids.has(p["id"]), "id %s is unique" % p["id"])
		seen_ids.append(p["id"])
		seen_orders.append(p["order"])
		_check(int(p["diameter_km"]) > 0, "%s diameter positive" % p["name"])
		_check(float(p["distance_au"]) > 0.0, "%s distance positive" % p["name"])
		_check(int(p["moons"]) >= 0, "%s moons non-negative" % p["name"])
		var tex = load(Planets.texture_path(p))
		_check(tex != null, "%s texture loads" % p["name"])

	# Physical sanity: Jupiter biggest, Mercury smallest, distances
	# strictly increasing away from the Sun.
	_check(Planets.get_planet(4)["name"] == "Jupiter", "5th planet is Jupiter")
	var biggest = Planets.get_planet(0)
	var smallest = Planets.get_planet(0)
	var prev_au = 0.0
	for p in Planets.all():
		if p["diameter_km"] > biggest["diameter_km"]:
			biggest = p
		if p["diameter_km"] < smallest["diameter_km"]:
			smallest = p
		_check(float(p["distance_au"]) > prev_au,
			"%s farther than the previous planet" % p["name"])
		prev_au = p["distance_au"]
	_check(biggest["name"] == "Jupiter", "Jupiter is the largest")
	_check(smallest["name"] == "Mercury", "Mercury is the smallest")
	_check(Planets.ordinal(1) == "1st" and Planets.ordinal(2) == "2nd"
		and Planets.ordinal(3) == "3rd" and Planets.ordinal(4) == "4th"
		and Planets.ordinal(11) == "11th", "ordinals")

	if failures == 0:
		print("ok - all planet data checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)
