extends SceneTree
## Dumps data/planets.gd as JSON on stdout for the TTS clip
## builder (build_clips.py) - the planet data stays the single
## source of truth, no second copy in Python.
## Run:
##   godot --path godot/planets_godot3 \
##     -s res://tools/tts/dump_planets.gd --audio-driver Dummy

const Planets = preload("res://data/planets.gd")


func _initialize() -> void:
	print(JSON.print(Planets.all()))
	quit(0)
