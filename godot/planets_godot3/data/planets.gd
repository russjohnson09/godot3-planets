extends Reference
## The eight planets, in order from the Sun. Display-independent:
## scenes read PLANETS through all()/get_planet() and never mutate it.
##
## Every entry carries:
##   id           snake_case id, also the texture filename
##   name         display name
##   order        position from the Sun (1 = closest)
##   tagline      one-line hook shown in the list row
##   diameter_km  mean diameter in kilometres
##   distance_au  mean distance from the Sun in astronomical units
##   day_length   one full rotation, in Earth days (hours stored as
##                fractions, e.g. 0.41 for Jupiter's ~10h day)
##   day_label    human-readable day length
##   year_label   human-readable year length
##   moons        confirmed moon count
##   description  short paragraph for the detail screen
##   fact         "did you know" hook for the detail screen

const PLANETS = [
	{
		"id": "mercury",
		"name": "Mercury",
		"order": 1,
		"tagline": "The swift planet",
		"diameter_km": 4879,
		"distance_au": 0.39,
		"day_length": 59.0,
		"day_label": "59 Earth days",
		"year_label": "88 Earth days",
		"moons": 0,
		"description": "Mercury is the smallest planet and the closest to the Sun. Its cratered surface looks a lot like our Moon.",
		"fact": "A day-night cycle on Mercury lasts 176 Earth days - the Sun rises, stops, and even appears to move backwards.",
	},
	{
		"id": "venus",
		"name": "Venus",
		"order": 2,
		"tagline": "The morning star",
		"diameter_km": 12104,
		"distance_au": 0.72,
		"day_length": 243.0,
		"day_label": "243 Earth days",
		"year_label": "225 Earth days",
		"moons": 0,
		"description": "Venus is wrapped in thick clouds of acid and is the hottest planet, hot enough to melt lead.",
		"fact": "Venus spins backwards, and so slowly that its day is longer than its year.",
	},
	{
		"id": "earth",
		"name": "Earth",
		"order": 3,
		"tagline": "Our home",
		"diameter_km": 12742,
		"distance_au": 1.0,
		"day_length": 1.0,
		"day_label": "24 hours",
		"year_label": "365 days",
		"moons": 1,
		"description": "Earth is the only planet known to have life. Oceans cover about 71% of its surface.",
		"fact": "Earth is the densest planet in the solar system.",
	},
	{
		"id": "mars",
		"name": "Mars",
		"order": 4,
		"tagline": "The red planet",
		"diameter_km": 6779,
		"distance_au": 1.52,
		"day_length": 1.03,
		"day_label": "24.6 hours",
		"year_label": "687 Earth days",
		"moons": 2,
		"description": "Mars gets its red colour from rusty iron dust. Robots and rovers have explored it for decades.",
		"fact": "Mars has the tallest volcano in the solar system - Olympus Mons is nearly three times the height of Everest.",
	},
	{
		"id": "jupiter",
		"name": "Jupiter",
		"order": 5,
		"tagline": "The giant",
		"diameter_km": 139820,
		"distance_au": 5.20,
		"day_length": 0.41,
		"day_label": "9.9 hours",
		"year_label": "12 Earth years",
		"moons": 95,
		"description": "Jupiter is the largest planet - all the other planets could fit inside it. It is a gas giant with no solid surface.",
		"fact": "The Great Red Spot is a storm bigger than Earth that has been raging for hundreds of years.",
	},
	{
		"id": "saturn",
		"name": "Saturn",
		"order": 6,
		"tagline": "The ringed planet",
		"diameter_km": 116460,
		"distance_au": 9.54,
		"day_length": 0.45,
		"day_label": "10.7 hours",
		"year_label": "29 Earth years",
		"moons": 146,
		"description": "Saturn is famous for its bright rings, made of billions of chunks of ice and rock.",
		"fact": "Saturn is the least dense planet - it would float in a big enough bathtub.",
	},
	{
		"id": "uranus",
		"name": "Uranus",
		"order": 7,
		"tagline": "The sideways planet",
		"diameter_km": 50724,
		"distance_au": 19.2,
		"day_length": 0.72,
		"day_label": "17.2 hours",
		"year_label": "84 Earth years",
		"moons": 28,
		"description": "Uranus is an ice giant that rolls around the Sun on its side, tipped over by about 98 degrees.",
		"fact": "Uranus has the coldest atmosphere of any planet, dropping to about -224 C.",
	},
	{
		"id": "neptune",
		"name": "Neptune",
		"order": 8,
		"tagline": "The windy planet",
		"diameter_km": 49244,
		"distance_au": 30.1,
		"day_length": 0.67,
		"day_label": "16.1 hours",
		"year_label": "165 Earth years",
		"moons": 16,
		"description": "Neptune is the farthest planet from the Sun - a dark, cold ice giant whipped by supersonic winds.",
		"fact": "Neptune was found with mathematics before anyone saw it through a telescope.",
	},
]


static func all() -> Array:
	return PLANETS


static func count() -> int:
	return PLANETS.size()


static func get_planet(index: int) -> Dictionary:
	return PLANETS[index]


static func texture_path(planet: Dictionary) -> String:
	return "res://assets/planets/%s.png" % planet["id"]


static func ordinal(n: int) -> String:
	if n == 1:
		return "1st"
	if n == 2:
		return "2nd"
	if n == 3:
		return "3rd"
	return "%dth" % n
