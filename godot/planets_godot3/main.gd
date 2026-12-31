extends Control
## Screen manager and entry point. Owns one visible "screen" at a
## time (planet list, planet detail, quiz) and the Back navigation
## between them: ui_cancel (Esc on desktop, Back on Android) pops to
## the list; at the list it quits.

const Planets = preload("res://data/planets.gd")
const PlanetList = preload("res://planets/planet_list.tscn")
const PlanetDetail = preload("res://planets/planet_detail.tscn")
const Quiz = preload("res://quiz/quiz.tscn")

onready var _host = $Margin/ScreenHost


func _ready() -> void:
	_apply_safe_area()
	show_list()


func show_list() -> void:
	var screen = PlanetList.instance()
	screen.connect("planet_selected", self, "_on_planet_selected")
	screen.connect("quiz_requested", self, "show_quiz")
	_swap(screen)


func show_detail(index: int) -> void:
	var screen = PlanetDetail.instance()
	_swap(screen)
	screen.setup(Planets.get_planet(index))
	screen.connect("back_requested", self, "show_list")


func show_quiz() -> void:
	var screen = Quiz.instance()
	screen.connect("back_requested", self, "show_list")
	_swap(screen)


func _on_planet_selected(index: int) -> void:
	show_detail(index)


func _swap(screen: Control) -> void:
	for child in _host.get_children():
		child.queue_free()
	_host.add_child(screen)


func current_screen_name() -> String:
	if _host.get_child_count() == 0:
		return ""
	return _host.get_child(0).name


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_tree().set_input_as_handled()
	if current_screen_name() == "PlanetList":
		get_tree().quit()
	else:
		show_list()


# Move the screen's top/bottom margins inside the display cutout and
# gesture-bar zones on notched phones; no-op where the safe area
# covers the whole window (desktop).
func _apply_safe_area() -> void:
	var safe = OS.get_window_safe_area()
	var window = OS.get_window_size()
	var margin = $Margin
	margin.margin_top = safe.position.y
	margin.margin_bottom = safe.position.y + safe.size.y - window.y
	margin.margin_left = safe.position.x
	margin.margin_right = safe.position.x + safe.size.x - window.x
