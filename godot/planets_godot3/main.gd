extends Control
## Screen manager and entry point. Owns one visible "screen" at a
## time (menu, planet list, planet detail, quiz) and the Back
## navigation between them: ui_cancel (Esc on desktop, Back on
## Android) pops to the menu; at the menu it quits.
##
## The menu is the home screen: "See the Planets" opens the list,
## the list links to detail and the quiz, and "< Menu" returns.

## Screen-size previews (dev, desktop): set PLANETS_WINDOW to a named
## preset or a literal "WxH" before launch -
##   PLANETS_WINDOW=phone     Moto G Stylus 5G (2024), portrait
##                            (1080x2400 at 0.5x; the reference phone)
##   PLANETS_WINDOW=1920x800  any size, 1:1
## Each preset renders the device's REAL canvas size and lets Godot's
## screen stretch scale it to the window - the layout, fonts included,
## is exactly what the device shows. PLANETS_SCALE overrides the
## preset's scale, PLANETS_SAFE_INSETS=l,t,r,b fakes the notch/gesture
## insets (see _safe_area_insets); scripts/run-at-size.sh sets all of
## this.

const WINDOW_PRESETS = {
	# The reference phone target (see ANDROID.MD): Moto G Stylus 5G
	# (2024), 2400x1080 physical = 1080x2400 portrait canvas, 20:9.
	# The insets mimic its portrait punch-hole camera cutout (top
	# ~105px - the real 100x105px "boston" device-tree region) and
	# gesture bar (bottom ~60px = 24dp at 2.5 density).
	"phone": {
		"canvas": Vector2(1080.0, 2400.0), "scale": 0.5, "insets": "0,105,0,60"
	},
	"moto-g-stylus": {
		"canvas": Vector2(1080.0, 2400.0), "scale": 0.5, "insets": "0,105,0,60"
	},
}

const Planets = preload("res://data/planets.gd")
const Menu = preload("res://menu/menu.tscn")
const PlanetList = preload("res://planets/planet_list.tscn")
const PlanetDetail = preload("res://planets/planet_detail.tscn")
const Quiz = preload("res://quiz/quiz.tscn")

onready var _host = $Margin/ScreenHost
onready var _music = $Music


func _ready() -> void:
	_apply_window_size()
	_apply_safe_area()
	connect("resized", self, "_apply_safe_area")
	show_menu()


func show_menu() -> void:
	var screen = Menu.instance()
	screen.connect("song_state_changed", self, "_on_song_state_changed")
	screen.connect("planets_requested", self, "show_list")
	_swap(screen)


func show_list() -> void:
	var screen = PlanetList.instance()
	screen.connect("planet_selected", self, "_on_planet_selected")
	screen.connect("quiz_requested", self, "show_quiz")
	screen.connect("song_state_changed", self, "_on_song_state_changed")
	screen.connect("back_requested", self, "show_menu")
	_swap(screen)


func show_detail(index: int) -> void:
	var screen = PlanetDetail.instance()
	_swap(screen)
	screen.setup(Planets.get_planet(index))
	screen.connect("back_requested", self, "show_list")
	screen.connect("narration_state_changed", self, "_on_song_state_changed")


func show_quiz() -> void:
	var screen = Quiz.instance()
	screen.connect("back_requested", self, "show_list")
	_swap(screen)


func _on_planet_selected(index: int) -> void:
	show_detail(index)


func _on_song_state_changed(playing: bool) -> void:
	_music.stream_paused = playing


func _swap(screen: Control) -> void:
	for child in _host.get_children():
		child.queue_free()
	_host.add_child(screen)
	# A leaving list screen cannot unpause the music itself once
	# freed, so the swap always restores it.
	_music.stream_paused = false


func current_screen_name() -> String:
	if _host.get_child_count() == 0:
		return ""
	return _host.get_child(0).name


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_tree().set_input_as_handled()
	if current_screen_name() == "Menu":
		get_tree().quit()
	else:
		show_menu()


func _apply_window_size() -> void:
	var spec: String = OS.get_environment("PLANETS_WINDOW").strip_edges().to_lower()
	if spec.empty():
		return
	var canvas: Vector2 = Vector2.ZERO
	var scale: float = 1.0
	if WINDOW_PRESETS.has(spec):
		canvas = WINDOW_PRESETS[spec]["canvas"]
		scale = WINDOW_PRESETS[spec]["scale"]
		# Preset safe-area insets apply unless the caller overrode them.
		var insets: String = WINDOW_PRESETS[spec].get("insets", "")
		if not insets.empty() and OS.get_environment("PLANETS_SAFE_INSETS").empty():
			OS.set_environment("PLANETS_SAFE_INSETS", insets)
	else:
		var parts: PoolStringArray = spec.split("x")
		if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
			canvas = Vector2(parts[0].to_float(), parts[1].to_float())
	var scale_spec: String = OS.get_environment("PLANETS_SCALE")
	if not scale_spec.empty() and scale_spec.is_valid_float():
		scale = scale_spec.to_float()
	if canvas == Vector2.ZERO or scale <= 0.0:
		return
	OS.set_window_size(Vector2(canvas.x * scale, canvas.y * scale))
	if scale != 1.0:
		# Viewport stretch renders the scene at the device's real
		# canvas size and blits it scaled - fonts scale too, so the
		# preview is pixel-faithful, not just ratio-faithful.
		get_tree().set_screen_stretch(
			SceneTree.STRETCH_MODE_VIEWPORT, SceneTree.STRETCH_ASPECT_KEEP, canvas
		)


# Mobile safe area (punch-hole camera / gesture bar): inset the
# Margin container so nothing interactive sits under system UI.
# Recomputed on resize. No-op on desktop - the env override is the
# desktop preview mechanism (PLANETS_SAFE_INSETS).
func _apply_safe_area() -> void:
	var insets = [0.0, 0.0, 0.0, 0.0]
	var os_name = OS.get_name()
	if os_name == "Android" or os_name == "iOS" \
			or not OS.get_environment("PLANETS_SAFE_INSETS").empty():
		insets = _safe_area_insets()
	var margin = $Margin
	margin.margin_left = insets[0]
	margin.margin_top = insets[1]
	margin.margin_right = -insets[2]
	margin.margin_bottom = -insets[3]


## Safe-area margins in canvas units, derived from the display's
## safe rect (screen px) through the viewport's final transform.
## Returns [left, top, right, bottom] (Godot 3 has no Vector4).
## PLANETS_SAFE_INSETS="l,t,r,b" overrides the query for
## notch/gesture-bar previews on desktop.
func _safe_area_insets() -> Array:
	var spec = OS.get_environment("PLANETS_SAFE_INSETS")
	if not spec.empty():
		var parts = spec.split(",")
		if parts.size() == 4:
			return [
				max(0.0, parts[0].to_float()),
				max(0.0, parts[1].to_float()),
				max(0.0, parts[2].to_float()),
				max(0.0, parts[3].to_float()),
			]
	var safe = Rect2(OS.get_window_safe_area())
	if safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return [0.0, 0.0, 0.0, 0.0]
	var viewport_safe = get_viewport().get_final_transform().affine_inverse().xform(safe)
	var full = get_viewport().get_visible_rect()
	return [
		max(0.0, viewport_safe.position.x - full.position.x),
		max(0.0, viewport_safe.position.y - full.position.y),
		max(0.0, full.end.x - viewport_safe.end.x),
		max(0.0, full.end.y - viewport_safe.end.y),
	]
