extends SceneTree
## Headless test for the screen manager: main.tscn shows the planet
## list, navigates to a detail screen and the quiz, and Back returns
## to the list.
## Run:
##   godot3 --path godot/planets_godot3 \
##     -s res://tests/test_main_launcher.gd --audio-driver Dummy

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
	var packed = load("res://main.tscn")
	_check(packed != null, "main.tscn loads")
	if packed == null:
		quit(1)
		return
	var main = packed.instance()
	root.add_child(main)

	for i in range(5):
		yield(self, "idle_frame")

	_check(main.current_screen_name() == "PlanetList",
		"starts on PlanetList (got %s)" % main.current_screen_name())
	var rows = main.get_node_or_null(
		"Margin/ScreenHost/PlanetList/Margin/VBox/Scroll/Rows"
	)
	_check(rows != null and rows.get_child_count() == 8,
		"list shows 8 planet rows")

	main.show_detail(3)
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "PlanetDetail",
		"detail screen shown")
	var title = main.get_node_or_null(
		"Margin/ScreenHost/PlanetDetail/Margin/VBox/TopBar/Title"
	)
	_check(title != null and title.text == "Mars",
		"detail title is Mars (got %s)" % (title.text if title else "none"))
	var facts = main.get_node_or_null(
		"Margin/ScreenHost/PlanetDetail/Margin/VBox/Scroll/Content/FactList"
	)
	_check(facts != null and facts.get_child_count() == 6,
		"detail shows 6 fact rows")

	main.show_quiz()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "Quiz", "quiz screen shown")
	var question = main.get_node_or_null(
		"Margin/ScreenHost/Quiz/Margin/VBox/Question"
	)
	_check(question != null and not question.text.empty(),
		"quiz shows a question")
	var answers = main.get_node_or_null(
		"Margin/ScreenHost/Quiz/Margin/VBox/Answers"
	)
	_check(answers != null and answers.get_child_count() == 4,
		"quiz shows 4 answer buttons")
	if answers != null:
		var labeled = true
		for b in answers.get_children():
			if b.text.empty():
				labeled = false
		_check(labeled, "every answer button has a label")

	main.show_list()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "PlanetList",
		"back to PlanetList")

	if failures == 0:
		print("ok - all launcher checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)
